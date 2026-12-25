import 'dart:developer';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/database/open_database.dart';
import 'package:spendwise/core/database/replace_data.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/photo_store.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/backup/data/backup_file.dart';
import 'package:spendwise/features/backup/domain/backup_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

final class const DriftBackupRepository(
  final AppDatabase _db,
  final PhotoStore _photos,

  /// The private folder of the app. The database is in it.
  final Directory _folder,
  final Clock _now,
) implements BackupRepository {
  Directory get _work => Directory('${_folder.path}/backup_work');

  @override
  Stream<DateTime?> watchLast() => _db
      .select(_db.appSettings)
      .watchSingle()
      .map(
        (row) => switch (row.lastBackupAt) {
          final at? => DateTime.fromMillisecondsSinceEpoch(at),
          null => null,
        },
      )
      .distinct();

  @override
  Future<DataSummary> current() => _summaryOf(_db);

  static Future<DataSummary> _summaryOf(AppDatabase db) async {
    final row = await db.entrySummary().getSingle();
    return (
      entries: row.entries,
      first: row.firstDay == null ? null : CalendarDate.parse(row.firstDay!),
      last: row.lastDay == null ? null : CalendarDate.parse(row.lastDay!),
    );
  }

  @override
  Future<Result<File>> create({String? password}) => _run(() async {
    final folder = await _emptyFolder('out');
    final copy = '${folder.path}/$databasePart';
    // Copying the open file is not safe: its newest data is in a second file.
    await _db.customStatement('VACUUM INTO ?', [copy]);

    final files = {databasePart: copy};
    for (final row in await _db.select(_db.transactionPhotos).get()) {
      final photo = _photos.fileOf(row.fileName);
      // A photo that is lost already does not stop the backup.
      if (photo.existsSync()) files['$photoPart${row.fileName}'] = photo.path;
    }
    final now = _now();
    final target =
        '${folder.path}/SpendWise-backup-${CalendarDate.of(now)}.zip';
    final version = _db.schemaVersion;
    await _pack(target, files, version, now, password);
    // It has no password.
    await File(copy).delete();
    return File(target);
  });

  // Static, because a function for another isolate takes everything along that
  // it can see, and an open database cannot travel.
  static Future<void> _pack(
    String target,
    Map<String, String> files,
    int version,
    DateTime madeAt,
    String? password,
  ) => Isolate.run(() {
    writeBackup(
      target,
      BackupManifest(
        databaseVersion: version,
        madeAt: madeAt,
        parts: {
          for (final MapEntry(:key, :value) in files.entries)
            key: File(value).lengthSync(),
        },
      ),
      files,
      password: password,
    );
    // Only a file that can be read again is a backup.
    readBackup(target, newestVersion: version, password: password);
  });

  static Future<BackupManifest> _unpack(
    String source,
    String target,
    int version,
    String? password,
  ) => Isolate.run(
    () => readBackup(
      source,
      newestVersion: version,
      password: password,
      unpackTo: target,
    ),
  );

  @override
  Future<Result<void>> markSaved() => guard(
    () => _db
        .update(_db.appSettings)
        .write(
          AppSettingsCompanion(
            lastBackupAt: Value(_now().millisecondsSinceEpoch),
          ),
        ),
  );

  @override
  Future<Result<OpenedBackup>> open(File file, {String? password}) =>
      _run(() async {
        final folder = await _emptyFolder('in');
        final target = folder.path;
        final version = _db.schemaVersion;
        final manifest = await _unpack(file.path, target, version, password);
        return OpenedBackup(
          madeAt: manifest.madeAt,
          summary: await _update('$target/$databasePart'),
          folder: folder,
        );
      });

  /// Checks the unpacked database and brings it to the current version.
  static Future<DataSummary> _update(String path) async {
    final db = AppDatabase(openFile(File(path)));
    try {
      final check = await db.customSelect('PRAGMA integrity_check').getSingle();
      if (check.data.values.single != 'ok') {
        throw const BackupRefused(FileProblem.damaged);
      }
      return await _summaryOf(db);
    } on BackupRefused {
      rethrow;
      // Whatever a strange file causes, the answer is the same.
      // ignore: avoid_catches_without_on_clauses
    } catch (error, stack) {
      log('Backup refused: ${error.runtimeType}', stackTrace: stack);
      throw const BackupRefused(FileProblem.damaged);
    } finally {
      await db.close();
    }
  }

  @override
  Future<Result<void>> restore(OpenedBackup backup) async {
    // First the photos. Their names are random, so none can replace another.
    // If the rest fails, the next start removes them again.
    final photos = await _run(() async {
      final folder = Directory('${backup.folder.path}/$photoPart');
      if (!folder.existsSync()) return;
      for (final photo in folder.listSync().whereType<File>()) {
        final target = _photos.fileOf(photo.uri.pathSegments.last);
        if (target.existsSync()) continue;
        final part = await photo.copy('${target.path}.part');
        await part.rename(target.path);
      }
    });
    if (photos case Err(:final failure)) return Err(failure);
    final result = await guard(
      () => _db.replaceWith(
        '${backup.folder.path}/$databasePart',
        madeAt: backup.madeAt,
      ),
    );
    return switch (result) {
      Err(failure: StorageFull()) || Ok() => result,
      Err() => const Err(BadFile(FileProblem.damaged)),
    };
  }

  @override
  Future<void> cleanUp() async {
    if (_work.existsSync()) await _work.delete(recursive: true);
  }

  @override
  Future<Result<void>> eraseAll() async {
    final result = await guard(_db.eraseEverything);
    if (result is! Ok) return result;
    return await _run(() async {
      await _photos.removeUnused(() async => {});
      await cleanUp();
      // The copies from before a migration hold the same data.
      for (final file in _folder.listSync().whereType<File>()) {
        if (file.uri.pathSegments.last.startsWith('spendwise.sqlite.v')) {
          await file.delete();
        }
      }
    });
  }

  Future<Directory> _emptyFolder(String name) async {
    final folder = Directory('${_work.path}/$name');
    if (folder.existsSync()) await folder.delete(recursive: true);
    return await folder.create(recursive: true);
  }

  Future<Result<T>> _run<T>(Future<T> Function() work) async {
    // The refusal is a normal answer. `guard` knows only its own errors.
    final result = await guard(() async {
      try {
        return Ok(await work());
      } on BackupRefused catch (refused) {
        return Err<T>(BadFile(refused.problem));
      }
    });
    return switch (result) {
      Ok(:final value) => value,
      Err(failure: StorageFull()) => const Err(StorageFull()),
      Err() => const Err(BadFile(FileProblem.unreachable)),
    };
  }
}
