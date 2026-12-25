import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/recurring/domain/recurring_repository.dart';
import 'package:spendwise/features/transactions/data/transaction_mapper.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';

final class const DriftRecurringRepository(
  final AppDatabase _db,
  final Clock _now,
  final String Function() _newId,
) implements RecurringRepository {
  @override
  Stream<List<RecurringItem>> watchAll() => _db
      .recurringItems()
      .map(
        (row) => (
          recurring: _toEntity(row.r),
          accountName: row.accountName,
          toAccountName: row.toAccountName,
          category: row.categoryName == null
              ? null
              : (
                  name: row.categoryName!,
                  icon: row.categoryIcon!,
                  color: row.categoryColor!,
                ),
        ),
      )
      .watch();

  @override
  Future<RecurringTransaction?> find(String id) => (_db.select(
    _db.recurringTransactions,
  )..where((r) => r.id.equals(id))).map(_toEntity).getSingleOrNull();

  @override
  Future<Result<void>> save(
    RecurringTransaction recurring,
    CalendarDate today,
  ) => guard(
    () => _db.transaction(() async {
      await _db
          .into(_db.recurringTransactions)
          .insertOnConflictUpdate(_toRow(recurring, _now()));
      await _create(recurring, today);
    }),
  );

  @override
  Future<Result<void>> delete(String id) => guard(
    () => (_db.delete(
      _db.recurringTransactions,
    )..where((r) => r.id.equals(id))).go(),
  );

  Future<List<RecurringTransaction>> _due(CalendarDate today) =>
      (_db.select(_db.recurringTransactions)
            ..where((r) => r.nextDueOn.isSmallerOrEqualValue(today.iso)))
          .map(_toEntity)
          .get();

  @override
  Future<int> countDue(CalendarDate today) async =>
      [for (final plan in await _due(today)) plan.dueUntil(today).length]
          .fold<int>(0, (sum, count) => sum + count);

  @override
  Future<Result<void>> createDue(CalendarDate today) => guard(
    () => _db.transaction(() async {
      for (final plan in await _due(today)) {
        await _create(plan, today);
      }
    }),
  );

  Future<void> _create(RecurringTransaction plan, CalendarDate today) async {
    final t = _db.transactions;
    // After a change of the rhythm, a due date can have its entry already.
    final existing = {
      ...await (_db.selectOnly(t)
            ..addColumns([t.recurringDueOn])
            ..where(t.recurringId.equals(plan.id)))
          .map((row) => row.read(t.recurringDueOn))
          .get(),
    };
    for (final date in plan.dueUntil(today)) {
      if (existing.contains(date.iso)) continue;
      await _db
          .into(_db.transactions)
          .insert(
            Transaction(
              id: _newId(),
              details: plan.details,
              amount: plan.amount,
              date: date,
              accountId: plan.accountId,
              note: plan.note,
              createdAt: _now(),
              source: (recurringId: plan.id, dueOn: date),
            ).toRow(_now()),
          );
    }
    final next = plan.upcoming.where((date) => today < date).firstOrNull;
    await (_db.update(_db.recurringTransactions)
          ..where((r) => r.id.equals(plan.id)))
        .write(RecurringTransactionsCompanion(nextDueOn: Value(next?.iso)));
  }
}

RecurringTransaction _toEntity(RecurringTransactionRow row) =>
    RecurringTransaction(
      id: row.id,
      details: switch (row.type) {
        'income' => Income(row.categoryId!),
        'expense' => Expense(row.categoryId!),
        _ => Transfer(row.toAccountId!),
      },
      amount: Money(row.amountMinor),
      accountId: row.accountId,
      note: row.note,
      // The table accepts only the names of this enum.
      frequency: Frequency.values.byName(row.frequency),
      start: CalendarDate.parse(row.startOn),
      end: _date(row.endOn),
      nextDue: _date(row.nextDueOn),
      remind: row.remind == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
    );

CalendarDate? _date(String? iso) =>
    iso == null ? null : CalendarDate.parse(iso);

RecurringTransactionsCompanion _toRow(RecurringTransaction plan, DateTime now) {
  final (:type, :categoryId, :toAccountId) = plan.details.columns;
  return RecurringTransactionsCompanion.insert(
    id: plan.id,
    type: type,
    amountMinor: plan.amount.paise,
    accountId: plan.accountId,
    toAccountId: Value(toAccountId),
    categoryId: Value(categoryId),
    note: Value(plan.note),
    frequency: plan.frequency.name,
    startOn: plan.start.iso,
    endOn: Value(plan.end?.iso),
    nextDueOn: Value(plan.nextDue?.iso),
    remind: Value(plan.remind ? 1 : 0),
    createdAt: plan.createdAt.millisecondsSinceEpoch,
    updatedAt: now.millisecondsSinceEpoch,
  );
}
