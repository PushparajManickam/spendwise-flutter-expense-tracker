import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/new_id.dart';
import 'package:spendwise/features/accounts/data/drift_account_repository.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/budgets/data/drift_budget_repository.dart';
import 'package:spendwise/features/categories/data/drift_category_repository.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/dashboard/data/drift_dashboard_repository.dart';
import 'package:spendwise/features/goals/data/drift_goal_repository.dart';
import 'package:spendwise/features/recurring/data/drift_recurring_repository.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/reports/data/drift_report_repository.dart';
import 'package:spendwise/features/transactions/data/drift_transaction_repository.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';

import 'database.dart';

/// 28 July 2026, 9:30 on the clock of the phone.
DateTime testNow() => DateTime(2026, 7, 28, 9, 30);

/// A real database with three accounts and three categories of its own.
class TestData {
  new() : db = memoryDatabase();

  final AppDatabase db;
  late final accounts = DriftAccountRepository(db, transactions, testNow);
  late final categories = DriftCategoryRepository(db, testNow);
  late final transactions = DriftTransactionRepository(db, testNow);
  late final recurring = DriftRecurringRepository(db, testNow, newId);
  late final budgets = DriftBudgetRepository(db, categories, testNow);
  late final goals = DriftGoalRepository(db, testNow);
  late final reports = DriftReportRepository(db, categories, testNow);
  late final dashboard = DriftDashboardRepository(
    db,
    accounts,
    categories,
    transactions,
    budgets,
    testNow,
  );

  Future<void> fill() async {
    // Only the accounts of the test, so that sums are easy to follow.
    await db.delete(db.accounts).go();
    for (final (id, name, type, opening) in [
      ('wallet', 'Wallet', AccountType.cash, 100000),
      ('bank', 'Bank', AccountType.bank, 0),
      ('card', 'Card', AccountType.creditCard, -5000),
    ]) {
      ok(
        await accounts.save(
          Account(
            id: id,
            name: name,
            type: type,
            openingBalance: Money(opening),
            createdAt: testNow().toUtc(),
          ),
        ),
      );
    }
    for (final (id, name, kind) in [
      ('snacks', 'Snacks', CategoryKind.expense),
      ('books', 'Books', CategoryKind.expense),
      ('pay', 'Pay', CategoryKind.income),
    ]) {
      ok(
        await categories.save(
          Category(
            id: id,
            name: name,
            kind: kind,
            icon: 'other',
            color: 'grey',
            createdAt: testNow().toUtc(),
          ),
        ),
      );
    }
  }

  Future<Map<String, int>> balances() async => {
    for (final (:account, :balance) in await accounts.balances())
      account.id: balance.paise,
  };

  Future<void> add(Transaction entry) async {
    ok(await transactions.save(entry));
  }
}

/// Rent of ₹250.00 from the wallet, every month from 1 August 2026.
RecurringTransaction plan({
  String id = 'rent',
  TransactionDetails details = const Expense('snacks'),
  int paise = 25000,
  Frequency frequency = Frequency.monthly,
  String start = '2026-08-01',
  String? end,
  String? next,
  String note = 'Rent',
  bool remind = false,
  String account = 'wallet',
}) => RecurringTransaction(
  id: id,
  details: details,
  amount: Money(paise),
  accountId: account,
  frequency: frequency,
  start: CalendarDate.parse(start),
  end: end == null ? null : CalendarDate.parse(end),
  nextDue: CalendarDate.parse(next ?? start),
  note: note,
  remind: remind,
  createdAt: testNow().toUtc(),
);

final CalendarDate testToday = CalendarDate.of(testNow());

var _count = 0;

Transaction entry({
  String? id,
  TransactionDetails details = const Expense('snacks'),
  int paise = 25000,
  String on = '2026-07-20',
  String account = 'wallet',
  String note = '',
  List<String> photos = const [],
  int? at,
}) => Transaction(
  id: id ?? 'entry ${_count++}',
  details: details,
  amount: Money(paise),
  date: CalendarDate.parse(on),
  accountId: account,
  note: note,
  photos: photos,
  createdAt: DateTime.fromMillisecondsSinceEpoch(at ?? _count, isUtc: true),
);

/// The value of a result that must not be a failure.
T ok<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError('$failure'),
};
