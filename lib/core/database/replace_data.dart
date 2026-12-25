import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/first_data.dart';

/// Exchanges all data at once. Each of them is one database transaction, so
/// the app always has either everything old or everything new.
extension ReplaceData on AppDatabase {
  /// Takes all rows of the file at [path], which has the current version.
  ///
  /// Only rows are copied, into the tables that the app has created. A file
  /// that somebody has changed cannot bring a structure of its own, and each
  /// row has to pass the same checks as always.
  Future<void> replaceWith(String path, {required DateTime madeAt}) async {
    // Not possible inside of a database transaction.
    await customStatement('ATTACH ? AS incoming', [path]);
    try {
      await transaction(() async {
        await _deleteAll();
        for (final table in allTables) {
          final columns = [
            for (final column in table.$columns)
              if (column.generatedAs == null) column.$name,
          ].join(', ');
          final name = table.actualTableName;
          await customUpdate(
            'INSERT INTO main.$name ($columns) '
            'SELECT $columns FROM incoming.$name',
            updates: {table},
          );
        }
        await update(appSettings).write(
          AppSettingsCompanion(
            lastBackupAt: Value(madeAt.millisecondsSinceEpoch),
          ),
        );
      });
    } finally {
      await customStatement('DETACH incoming');
    }
  }

  /// Begins like a new app.
  Future<void> eraseEverything() async {
    await transaction(() async {
      await _deleteAll();
      await addFirstData(this);
    });
    // SQLite only marks deleted rows as free. This removes them from the file.
    await customStatement('VACUUM');
    await customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
  }

  /// In reverse, because a table stands after the ones it needs.
  Future<void> _deleteAll() async {
    for (final table in allTables.toList().reversed) {
      await customUpdate(
        'DELETE FROM main.${table.actualTableName}',
        updates: {table},
      );
    }
  }
}
