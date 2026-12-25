import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/open_database.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/phone_photo_store.dart';
import 'package:spendwise/features/backup/data/backup_file.dart';
import 'package:spendwise/features/backup/data/drift_backup_repository.dart';
import 'package:spendwise/features/backup/domain/backup_repository.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:sqlite3/sqlite3.dart' as raw;

import '../../drift/app/generated/schema.dart';
import '../../support/entries.dart';
import '../../support/phone.dart';

/// A phone with its own database and photos.
class _Side {
  final data = TestData();
  final Directory folder = temporaryFolder();
  late final photos = PhonePhotoStore(
    Directory('${folder.path}/photos')..createSync(),
  );
  late final backups = DriftBackupRepository(data.db, photos, folder, testNow);

  Future<void> fill(String note, {String photo = 'a.jpg'}) async {
    await data.fill();
    photos.fileOf(photo).writeAsBytesSync(List.generate(5000, (i) => i % 251));
    await data.add(entry(note: note, photos: [photo], paise: 1234));
    await data.add(entry(details: const Transfer('bank'), on: '2026-06-01'));
    ok(await data.recurring.save(plan(), testToday));
  }

  /// Every row of every table.
  Future<Map<String, List<Object>>> rows() async => {
    for (final table in data.db.allTables)
      table.actualTableName: [
        for (final row
            in await data.db
                .customSelect('SELECT * FROM ${table.actualTableName}')
                .get())
          {...row.data}..remove('last_backup_at'),
      ],
  };
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late _Side old;
  late _Side now;
  setUp(() async {
    old = _Side();
    now = _Side();
    await old.fill('from the old phone');
    await now.fill('from this phone', photo: 'b.jpg');
  });
  tearDown(() async {
    await old.data.db.close();
    await now.data.db.close();
  });

  FileProblem refused(Result<Object?> result) => switch (result) {
    Err(failure: BadFile(:final problem)) => problem,
    _ => fail('$result'),
  };

  /// A copy that the next backup does not delete.
  Future<File> made({String? password}) async {
    final file = ok(await old.backups.create(password: password));
    return await file.copy('${old.folder.path}/kept.zip');
  }

  for (final password in [null, 'correct horse']) {
    test('J1: all rows and photos move to another phone, '
        '${password == null ? 'open' : 'with a password'}', () async {
      final file = await made(password: password);
      final before = await now.rows();
      final opened = ok(await now.backups.open(file, password: password));
      expect(opened.madeAt.toLocal(), testNow());
      expect(opened.summary.entries, 2);
      expect('${opened.summary.first}', '2026-06-01');
      expect(await now.rows(), before, reason: 'only looked at');

      ok(await now.backups.restore(opened));
      expect(await now.rows(), await old.rows());
      expect(
        now.photos.fileOf('a.jpg').readAsBytesSync(),
        old.photos.fileOf('a.jpg').readAsBytesSync(),
      );
      expect(await now.backups.watchLast().first, testNow());
      final broken = await now.data.db
          .customSelect('PRAGMA foreign_key_check')
          .get();
      expect(broken, isEmpty);

      await now.backups.cleanUp();
      expect(Directory('${now.folder.path}/backup_work').existsSync(), isFalse);
      // Detached again, so it also works a second time.
      ok(
        await now.backups.restore(
          ok(await now.backups.open(file, password: password)),
        ),
      );
    });
  }

  test('J1: with a password, nothing readable is left behind', () async {
    final file = await made(password: 'correct horse');
    bool has(File file) =>
        String.fromCharCodes(file.readAsBytesSync())
            .contains('from the old phone');
    expect(has(file), isFalse);
    expect(
      Directory('${old.folder.path}/backup_work')
          .listSync(recursive: true)
          .whereType<File>(),
      hasLength(1),
    );
  });

  test('J1: a computer program can check the file', () async {
    final file = await made();
    final result = Process.runSync('unzip', ['-t', file.path]);
    expect(result.exitCode, 0, reason: '${result.stdout}');
  }, skip: Platform.isLinux ? false : 'needs unzip');

  group('J1: refused, and nothing changes:', () {
    late Map<String, List<Object>> before;
    setUp(() async => before = await now.rows());
    tearDown(() async => expect(await now.rows(), before));

    File file(List<int> bytes) =>
        File('${now.folder.path}/chosen')..writeAsBytesSync(bytes);

    test('something else', () async {
      for (final bytes in [
        <int>[],
        'hello'.codeUnits,
        [0x50, 0x4b, 3, 4],
      ]) {
        expect(
          refused(await now.backups.open(file(bytes))),
          anyOf(FileProblem.notABackup, FileProblem.damaged),
        );
      }
      final zip = '${now.folder.path}/other.zip';
      Process.runSync('zip', ['-j', zip, old.photos.fileOf('a.jpg').path]);
      if (File(zip).existsSync()) {
        expect(
          refused(await now.backups.open(File(zip))),
          FileProblem.notABackup,
        );
      }
    });

    test('no password, or a wrong one', () async {
      final locked = await made(password: 'correct horse');
      expect(
        refused(await now.backups.open(locked)),
        FileProblem.passwordNeeded,
      );
      expect(
        refused(await now.backups.open(locked, password: 'wrong horse')),
        FileProblem.wrongPassword,
      );
    });

    for (final password in [null, 'correct horse']) {
      test('one changed byte anywhere, or an end that is missing, '
          '${password == null ? 'open' : 'with a password'}', () async {
        final bytes = (await made(password: password)).readAsBytesSync();
        for (var at = 40; at < bytes.length - 400; at += bytes.length ~/ 12) {
          final changed = Uint8List.fromList(bytes)..[at] ^= 0x10;
          final result = await now.backups.open(
            file(changed),
            password: password,
          );
          // A byte that carries no data, for example a date, may differ.
          if (result case Ok(value: final opened)) {
            expect(opened.summary.entries, 2);
            expect(
              File('${opened.folder.path}/photos/a.jpg').readAsBytesSync(),
              old.photos.fileOf('a.jpg').readAsBytesSync(),
            );
          }
        }
        expect(
          refused(
            await now.backups.open(
              file(bytes.sublist(0, bytes.length ~/ 2)),
              password: password,
            ),
          ),
          FileProblem.damaged,
        );
      });
    }

    /// A file that is packed correctly but made by hand.
    Future<File> packed({
      required void Function(raw.Database db) change,
      int version = 3,
      Map<String, String> more = const {},
    }) async {
      final path = '${now.folder.path}/hand.sqlite';
      if (File(path).existsSync()) File(path).deleteSync();
      await old.data.db.customStatement('VACUUM INTO ?', [path]);
      final db = raw.sqlite3.open(path);
      change(db);
      db.close();
      final files = {databasePart: path, ...more};
      final target = '${now.folder.path}/hand.zip';
      writeBackup(
        target,
        BackupManifest(
          databaseVersion: version,
          madeAt: testNow(),
          parts: {
            for (final MapEntry(:key, :value) in files.entries)
              key: File(value).lengthSync(),
          },
        ),
        files,
      );
      return File(target);
    }

    test('a newer version', () async {
      expect(
        refused(
          await now.backups.open(await packed(change: (_) {}, version: 99)),
        ),
        FileProblem.tooNew,
      );
    });

    test('a photo that wants to be written somewhere else', () async {
      final photo = old.photos.fileOf('a.jpg').path;
      for (final name in ['photos/../../evil', '/tmp/evil', 'photos/..']) {
        expect(
          refused(
            await now.backups.open(
              await packed(change: (_) {}, more: {name: photo}),
            ),
          ),
          FileProblem.damaged,
          reason: name,
        );
      }
    });

    test('a row that breaks a rule', () async {
      final result = await now.backups.open(
        await packed(
          change: (db) => db
            ..execute('PRAGMA ignore_check_constraints = ON')
            ..execute('UPDATE accounts SET opening_balance_minor = 1 << 60'),
        ),
      );
      expect(refused(result), FileProblem.damaged);
    });

    test('a file without a table', () async {
      final result = await now.backups.open(
        await packed(change: (db) => db.execute('DROP TABLE budget_alerts')),
      );
      final problem = switch (result) {
        Ok(:final value) => refused(await now.backups.restore(value)),
        _ => refused(result),
      };
      expect(problem, FileProblem.damaged);
    });
  });

  for (final version in GeneratedHelper.versions) {
    test('J1: a backup of database version $version is restored', () async {
      final path = '${now.folder.path}/old.sqlite';
      final verifier = SchemaVerifier(GeneratedHelper());
      final old = (await verifier.schemaAt(version)).rawDatabase
        ..execute('INSERT INTO app_settings (id, updated_at) VALUES (1, 1)')
        ..execute(
          "INSERT INTO accounts VALUES ('old', 'Old', 'cash', 'INR', 700, "
          'NULL, 1, 1)',
        )
        ..execute('PRAGMA user_version = $version')
        ..execute('VACUUM INTO ?', [path]);
      addTearDown(old.close);
      final target = '${now.folder.path}/old.zip';
      writeBackup(
        target,
        BackupManifest(
          databaseVersion: version,
          madeAt: testNow(),
          parts: {databasePart: File(path).lengthSync()},
        ),
        {databasePart: path},
      );
      ok(await now.backups.restore(ok(await now.backups.open(File(target)))));
      expect(await now.data.balances(), {'old': 700});
      expect((await now.backups.current()).entries, 0);
    });
  }

  test('J1: a trigger in the file does not arrive', () async {
    final path = '${now.folder.path}/hand.sqlite';
    await old.data.db.customStatement('VACUUM INTO ?', [path]);
    raw.sqlite3.open(path)
      ..execute(
        'CREATE TRIGGER evil AFTER INSERT ON transactions '
        'BEGIN DELETE FROM accounts; END',
      )
      ..close();
    final target = '${now.folder.path}/hand.zip';
    writeBackup(
      target,
      BackupManifest(
        databaseVersion: 3,
        madeAt: testNow(),
        parts: {databasePart: File(path).lengthSync()},
      ),
      {databasePart: path},
    );
    ok(await now.backups.restore(ok(await now.backups.open(File(target)))));
    final triggers = await now.data.db
        .customSelect("SELECT * FROM sqlite_schema WHERE name = 'evil'")
        .get();
    expect(triggers, isEmpty);
    expect((await now.data.balances()).keys, contains('wallet'));
  });

  test('J1: restores into the file of the app, while a page is open', () async {
    final folder = temporaryFolder();
    final path = '${folder.path}/spendwise.sqlite';
    final db = AppDatabase(openFile(File(path)));
    final photos = PhonePhotoStore(
      Directory('${folder.path}/photos')..createSync(),
    );
    final backups = DriftBackupRepository(db, photos, folder, testNow);
    final seen = <int>[];
    final page = db
        .select(db.transactions)
        .watch()
        .listen((rows) => seen.add(rows.length));
    final file = await made();
    ok(await backups.restore(ok(await backups.open(file))));
    expect((await backups.current()).entries, 2);
    await pumpEventQueue(times: 200);
    expect(seen.last, 2, reason: 'the open page shows the new data');
    await page.cancel();
    await db.close();

    final again = AppDatabase(openFile(File(path)));
    expect(await again.select(again.transactions).get(), hasLength(2));
    await again.close();
  });

  test('S5: erasing leaves nothing in the files', () async {
    final folder = temporaryFolder();
    final file = File('${folder.path}/spendwise.sqlite');
    final db = AppDatabase(openFile(file));
    addTearDown(db.close);
    File('${file.path}.v1').writeAsStringSync('from before');
    final photos = PhonePhotoStore(
      Directory('${folder.path}/photos')..createSync(),
    );
    photos.fileOf('a.jpg').createSync();
    await db.customStatement(
      "INSERT INTO accounts VALUES ('x', 'Very private name', 'cash', 'INR', "
      '0, NULL, 1, 1)',
    );
    ok(await DriftBackupRepository(db, photos, folder, testNow).eraseAll());
    expect(
      [for (final one in await db.select(db.accounts).get()) one.name],
      ['Cash'],
    );
    expect(await db.select(db.categories).get(), hasLength(greaterThan(5)));
    final left = folder.listSync(recursive: true).whereType<File>();
    expect(left.map((file) => file.path), isNot(contains('${file.path}.v1')));
    for (final file in left) {
      expect(
        String.fromCharCodes(file.readAsBytesSync()),
        isNot(contains('Very private')),
        reason: file.path,
      );
    }
    expect(photos.fileOf('a.jpg').existsSync(), isFalse);
  });

  test('J1: a lost photo does not stop a backup', () async {
    old.photos.fileOf('a.jpg').deleteSync();
    final opened = ok(await now.backups.open(await made()));
    ok(await now.backups.restore(opened));
    expect(opened, isA<OpenedBackup>());
  });
}
