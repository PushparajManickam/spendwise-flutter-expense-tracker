import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.steps.dart';
import 'package:spendwise/core/database/first_data.dart';

part 'app_database.g.dart';

@DriftDatabase(include: {'tables.drift', 'queries.drift'})
class AppDatabase extends _$AppDatabase {
  new(super.e);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    // One database transaction, with the version number in it. If the phone
    // stops the app during its first start, the next start begins with an
    // empty file again. Drift alone would leave half of the tables behind and
    // then fail at every start.
    onCreate: (m) => transaction(() async {
      await m.createAll();
      await addFirstData(this);
      await customStatement('PRAGMA user_version = $schemaVersion');
    }),
    onUpgrade: (m, from, to) async {
      // Has no effect inside a database transaction, so it stands out here.
      await customStatement('PRAGMA foreign_keys = OFF');
      // One database transaction, with the check and the version number in it.
      // If something does not fit, the file stays exactly as it was.
      await transaction(() async {
        await m.runMigrationSteps(
          from: from,
          to: to,
          steps: migrationSteps(
            from1To2: _from1To2,
            from2To3: (m, schema) => m.addColumn(
              schema.appSettings,
              schema.appSettings.lastBackupAt,
            ),
          ),
        );
        final broken = await customSelect('PRAGMA foreign_key_check').get();
        if (broken.isNotEmpty) {
          throw StateError('Broken references: ${broken.length}');
        }
      });
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  /// Reads several queries as one moment in time, and again after every change
  /// of [tables]. With one stream for each query, a balance could already
  /// include an entry that the spending beside it still misses.
  Stream<T> watchTogether<T>(
    Set<ResultSetImplementation<dynamic, dynamic>> tables,
    Future<T> Function() read,
  ) {
    // Drift gives the same stream to everyone with the same SQL text, whatever
    // tables they name. So the names have to be a part of the text.
    final names = [for (final table in tables) table.entityName]..sort();
    return customSelect(
      'SELECT 1 /* ${names.join(', ')} */',
      readsFrom: tables,
    ).watch().asyncMap((_) => transaction(read));
  }
}

/// Budgets, recurring transactions and goals. It only adds, so no entry of the
/// user is rewritten. `schema` is the stored version 2 and never changes.
Future<void> _from1To2(Migrator m, Schema2 schema) async {
  final Schema2(:transactions, :appSettings) = schema;
  await m.createTable(schema.recurringTransactions);
  await m.createTable(schema.savingsGoals);
  await m.addColumn(transactions, transactions.recurringDueOn);
  await m.addColumn(transactions, transactions.recurringId);
  await m.addColumn(transactions, transactions.goalId);
  await m.addColumn(appSettings, appSettings.reminderMinute);
  await m.create(schema.transactionsOncePerDueDate);
  await m.createTable(schema.budgets);
  await m.create(schema.budgetsOneOverall);
  await m.createTable(schema.budgetLimits);
  await m.createTable(schema.budgetAlerts);
  await m.createTable(schema.goalContributions);
  await m.create(schema.goalMovements);
}
