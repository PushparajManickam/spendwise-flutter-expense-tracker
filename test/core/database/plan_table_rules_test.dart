import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';

import '../../support/database.dart';

/// The tables of version 2 refuse wrong rows too. See `table_rules_test.dart`.
void main() {
  late AppDatabase db;
  setUp(() async {
    db = memoryDatabase();
    for (final sql in [
      _account('wallet'),
      _account('bank'),
      _category('pay', 'income'),
      _category('snacks', 'expense'),
      _budget('all', null),
      _budget('one', 'snacks'),
      _limit('one'),
      "INSERT INTO budget_alerts VALUES ('one', '2026-12', 80)",
      _plan('rent'),
      _goal('trip', account: 'bank'),
      _contribution('c'),
      _entry('due', extra: "'rent', '2026-12-24', NULL"),
    ]) {
      await db.customStatement(sql);
    }
  });
  tearDown(() => db.close());

  const reference = 'FOREIGN KEY constraint failed';
  const unique = 'UNIQUE constraint failed';

  final refused = <String, (String, String)>{
    'E1: a second budget for everything': (_budget('x', null), unique),
    'E2: a second budget for a category': (_budget('x', 'snacks'), unique),
    'E2: a budget for income': (_budget('x', 'pay'), reference),
    'a limit of zero': (_limit('all', limit: '0'), 'limit_minor BETWEEN'),
    'a month that does not exist': (_limit('all', month: '2026-13'), 'month'),
    'a month with a day': (_limit('all', month: '2026-12-01'), 'month'),
    'the same limit twice': (_limit('one'), unique),
    'an end for one month only': (
      _limit('all', limit: 'NULL', only: 1),
      'limit_minor IS NOT NULL',
    ),
    'a limit without a budget': (_limit('no'), reference),
    'E6: a warning twice': (
      "INSERT INTO budget_alerts VALUES ('one', '2026-12', 80)",
      unique,
    ),
    'E6: a warning at 90%': (
      "INSERT INTO budget_alerts VALUES ('one', '2026-12', 90)",
      'threshold IN',
    ),
    'an unknown rhythm': (_plan('x', frequency: 'hourly'), 'frequency IN'),
    'a plan that ends before it starts': (
      _plan('x', end: "'2026-11-30'"),
      'end_on >= start_on',
    ),
    'a plan with an income category': (_plan('x', category: 'pay'), reference),
    'F: one due date twice': (
      _entry('x', extra: "'rent', '2026-12-24', NULL"),
      unique,
    ),
    'a goal of zero': (_goal('x', target: 0), 'target_minor BETWEEN'),
    'a goal without a name': (_goal('x', name: ''), 'length(name)'),
    'a contribution of zero': (_contribution('x', amount: 0), 'amount_minor'),
    'a contribution without a goal': (
      _contribution('x', goal: 'no'),
      reference,
    ),
    'deleting the account of a goal': (
      "DELETE FROM accounts WHERE id = 'bank'",
      reference,
    ),
    'deleting the category of a budget': (
      "DELETE FROM categories WHERE id = 'snacks'",
      reference,
    ),
    'S4: a reminder at 24:00': (
      'UPDATE app_settings SET reminder_minute = 1440',
      'reminder_minute BETWEEN',
    ),
  };
  for (final MapEntry(key: name, value: (sql, reason)) in refused.entries) {
    test('refuses: $name', () async {
      await expectLater(
        db.customStatement(sql),
        throwsA(
          isA<SqliteException>().having(
            (error) => error.message,
            'reason',
            contains(reason),
          ),
        ),
      );
    });
  }

  final accepted = <String, String>{
    'one amount from a month on and another for that month alone': _limit(
      'one',
      only: 1,
    ),
    'E3: the end of a budget': _limit('one', month: '2027-01', limit: 'NULL'),
    'another due date': _entry('x', extra: "'rent', '2026-12-25', NULL"),
    'two goals with one name': _goal('x'),
  };
  for (final MapEntry(key: name, value: sql) in accepted.entries) {
    test('accepts: $name', () => db.customStatement(sql));
  }

  test('limits and warnings go with their budget', () async {
    await db.customStatement("DELETE FROM budgets WHERE id = 'one'");
    expect(await db.select(db.budgetLimits).get(), isEmpty);
    expect(await db.select(db.budgetAlerts).get(), isEmpty);
  });

  test('entries stay when their plan or their goal is deleted', () async {
    await db.customStatement(
      _entry('moved', type: 'transfer', extra: "NULL, NULL, 'trip'"),
    );
    await db.customStatement('DELETE FROM recurring_transactions');
    await db.customStatement('DELETE FROM savings_goals');
    final entries = await db.select(db.transactions).get();
    expect(entries, hasLength(2));
    expect(entries.map((one) => one.recurringId), everyElement(isNull));
    expect(entries.map((one) => one.goalId), everyElement(isNull));
    expect(await db.select(db.goalContributions).get(), isEmpty);
  });
}

String _account(String id) =>
    "INSERT INTO accounts VALUES ('$id', '$id', 'cash', 'INR', 0, NULL, 1, 1)";

String _category(String id, String kind) =>
    "INSERT INTO categories VALUES ('$id', '$kind', '$id', 'icon', 'red', "
    'NULL, 1, 1)';

String _budget(String id, String? category) =>
    'INSERT INTO budgets (id, category_id, created_at, updated_at) VALUES '
    "('$id', ${category == null ? 'NULL' : "'$category'"}, 1, 1)";

String _limit(
  String budget, {
  String month = '2026-12',
  int only = 0,
  String limit = '100',
}) => "INSERT INTO budget_limits VALUES ('$budget', '$month', $only, $limit)";

String _plan(
  String id, {
  String frequency = 'monthly',
  String category = 'snacks',
  String end = 'NULL',
}) =>
    'INSERT INTO recurring_transactions (id, type, amount_minor, account_id, '
    'category_id, frequency, start_on, end_on, created_at, updated_at) VALUES '
    "('$id', 'expense', 100, 'wallet', '$category', '$frequency', "
    "'2026-12-01', $end, 1, 1)";

String _goal(
  String id, {
  String name = 'Trip',
  int target = 100,
  String? account,
}) =>
    'INSERT INTO savings_goals (id, name, target_minor, account_id, '
    "created_at, updated_at) VALUES ('$id', '$name', $target, "
    "${account == null ? 'NULL' : "'$account'"}, 1, 1)";

String _contribution(String id, {String goal = 'trip', int amount = 100}) =>
    "INSERT INTO goal_contributions VALUES ('$id', '$goal', $amount, "
    "'2026-12-24', 1, 1)";

/// [extra] is the plan, its due date and the goal.
String _entry(String id, {required String extra, String type = 'expense'}) =>
    'INSERT INTO transactions (id, type, amount_minor, occurred_on, '
    'account_id, to_account_id, category_id, note, created_at, updated_at, '
    "recurring_id, recurring_due_on, goal_id) VALUES ('$id', '$type', 100, "
    "'2026-12-24', 'wallet', "
    "${type == 'transfer' ? "'bank', NULL" : "NULL, 'snacks'"}, '', 1, 1, "
    '$extra)';
