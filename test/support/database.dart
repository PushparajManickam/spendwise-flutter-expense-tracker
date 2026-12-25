import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:spendwise/core/database/app_database.dart';

/// A new database in memory, on the same SQLite as in the app.
AppDatabase memoryDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);
