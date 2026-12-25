import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/open_database.dart';
import 'package:sqlite3/sqlite3.dart' as raw;

import 'generated/schema.dart';

final int _newest = GeneratedHelper.versions.last;

const _rows = [
  '''
INSERT INTO app_settings (id, month_start_day, theme, updated_at)
     VALUES (1, 25, 'dark', 1)''',
  '''
INSERT INTO accounts VALUES
     ('cash', 'Cash', 'cash', 'INR', 100000, NULL, 1, 1),
     ('bank', 'Bank', 'bank', 'INR', 0, NULL, 1, 1)''',
  '''
INSERT INTO categories VALUES
     ('food', 'expense', 'Food', 'food', 'orange', NULL, 1, 1)''',
  '''
INSERT INTO transactions (id, type, amount_minor, occurred_on, account_id,
       to_account_id, category_id, note, created_at, updated_at) VALUES
     ('a', 'expense', 2500, '2026-12-01', 'cash', NULL, 'food', 'Tea', 1, 1),
     ('b', 'transfer', 4000, '2026-12-02', 'cash', 'bank', NULL, '', 2, 2)''',
  "INSERT INTO transaction_photos VALUES ('a', 0, 'p.jpg')",
];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final verifier = SchemaVerifier(GeneratedHelper());

  // Every old version goes to the newest one, whatever that is.
  for (final from in GeneratedHelper.versions.where((v) => v < _newest)) {
    test('$from to $_newest: the structure is the one of a new '
        'database', () async {
      final db = AppDatabase(await verifier.startAt(from));
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, _newest);
    });
  }

  test('1 to $_newest: every row and every balance is still right', () async {
    final schema = await verifier.schemaAt(1);
    _rows.forEach(schema.rawDatabase.execute);
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, _newest);

    expect(
      {
        for (final r in await db.accountBalances().get())
          r.a.id: r.balanceMinor,
      },
      {'cash': 93500, 'bank': 4000},
    );
    final settings = await db.select(db.appSettings).getSingle();
    expect(
      (
        settings.monthStartDay,
        settings.theme,
        settings.reminderMinute,
        settings.lastBackupAt,
      ),
      (25, 'dark', 540, null),
    );
    final entry = await (db.select(
      db.transactions,
    )..where((t) => t.id.equals('a'))).getSingle();
    expect((entry.note, entry.recurringId, entry.goalId), ('Tea', null, null));
    expect(await db.select(db.transactionPhotos).get(), hasLength(1));
    // The new rules hold for the old table too.
    for (final change in [
      "recurring_id = 'nobody', recurring_due_on = '2026-12-01' WHERE id = 'a'",
      "goal_id = 'nobody' WHERE id = 'b'",
    ]) {
      await expectLater(
        db.customStatement('UPDATE transactions SET $change'),
        throwsA(anything),
      );
    }
  });

  group('with a real file,', () {
    late Directory folder;
    late String path;
    setUp(() {
      folder = Directory.systemTemp.createTempSync('spendwise');
      path = '${folder.path}/spendwise.sqlite';
    });
    tearDown(() => folder.deleteSync(recursive: true));

    Future<void> writeOld([List<String> more = const []]) async {
      final old = (await verifier.schemaAt(1)).rawDatabase
        ..execute('PRAGMA foreign_keys = OFF');
      [..._rows, ...more, 'PRAGMA user_version = 1'].forEach(old.execute);
      old.execute('VACUUM INTO ?', [path]);
    }

    (int version, int objects, int entries) look(String path) {
      final db = raw.sqlite3.open(path);
      int count(String table) =>
          db.select('SELECT COUNT(*) AS n FROM $table').single['n'] as int;
      final state = (
        db.userVersion,
        count('sqlite_schema'),
        count('transactions'),
      );
      db.close();
      return state;
    }

    test(
      'a migration that does not fit changes nothing, at every start',
      () async {
        await writeOld([
          "UPDATE transactions SET account_id = 'gone' WHERE id = 'a'",
        ]);
        final before = look(path);
        for (var start = 1; start <= 2; start++) {
          final db = AppDatabase(openFile(File(path)));
          await expectLater(
            db.select(db.accounts).get(),
            throwsA(anything),
            reason: 'start $start',
          );
          await db.close();
          expect(look(path), before);
        }
      },
    );

    test('the old database is copied first, and only once', () async {
      await writeOld();
      copyBeforeMigration(path, _newest);
      expect(look('$path.v1'), look(path));
      expect(File('$path.v1.part').existsSync(), isFalse);

      final db = AppDatabase(openFile(File(path)));
      expect(await db.select(db.transactions).get(), hasLength(2));
      await db.close();
      expect(look(path).$1, _newest);
      copyBeforeMigration(path, _newest);
      expect(File('$path.v$_newest').existsSync(), isFalse);
      expect(look('$path.v1').$1, 1);
    });

    test('without an old database there is no copy', () {
      copyBeforeMigration(path, _newest);
      File(path).createSync();
      copyBeforeMigration(path, _newest);
      expect(folder.listSync(), hasLength(1));
    });
  });
}
