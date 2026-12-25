import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/services/app_folder.dart';
import 'package:sqlite3/sqlite3.dart';

/// Opens the database in the private folder of the app.
Future<AppDatabase> openDatabase() async {
  final folder = await appFolder();
  final file = File('${folder.path}/spendwise.sqlite');
  final database = AppDatabase(openFile(file));
  final path = file.path;
  final version = database.schemaVersion;
  await Isolate.run(() => copyBeforeMigration(path, version));
  return database;
}

/// Keeps a complete copy of a database that is older than [version], for the
/// case that the migration goes wrong in a way that no test has thought of.
/// Without room for the copy it throws, and nothing is migrated.
void copyBeforeMigration(String path, int version) {
  if (!File(path).existsSync()) return;
  final db = sqlite3.open(path);
  try {
    final old = db.userVersion;
    // 0 is a first start that was cut off. There is nothing to keep.
    if (old == 0 || old >= version) return;
    final copy = '$path.v$old';
    // First under another name. So a copy that breaks off is never trusted.
    final part = File('$copy.part');
    if (part.existsSync()) part.deleteSync();
    db.execute('VACUUM INTO ?', [part.path]);
    part.renameSync(copy);
  } finally {
    db.close();
  }
}

/// Queries run in a background isolate, beside the work of the screen.
QueryExecutor openFile(File file) => NativeDatabase.createInBackground(
  file,
  setup: (raw) => raw
    ..execute('PRAGMA journal_mode = WAL')
    // What was reported as saved survives a power cut.
    ..execute('PRAGMA synchronous = FULL')
    // Waits up to five seconds instead of failing when the file is in use.
    ..execute('PRAGMA busy_timeout = 5000'),
);
