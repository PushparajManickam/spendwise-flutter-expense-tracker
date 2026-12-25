import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:spendwise/core/database/app_database.dart';

/// Opens the database in the private folder of the app.
Future<AppDatabase> openDatabase() async {
  final folder = await getApplicationSupportDirectory();
  return AppDatabase(openFile(File('${folder.path}/spendwise.sqlite')));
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
