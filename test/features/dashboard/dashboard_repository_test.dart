import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/features/dashboard/data/drift_dashboard_repository.dart';
import 'package:spendwise/features/dashboard/domain/dashboard.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/year_month.dart';

import '../../support/entries.dart';

void main() {
  late TestData data;
  setUp(() async {
    data = TestData();
    await data.fill();
  });
  tearDown(() => data.db.close());

  Future<DashboardData> read([YearMonth? month]) =>
      data.dashboard.watch(month: month).first;

  test('without entries, everything is zero', () async {
    final board = await read();
    expect(board.month, YearMonth(2026, 7));
    expect(board.firstMonth, board.currentMonth);
    expect(board.totalBalance, const Money(95000));
    expect((board.income, board.spending), (Money.zero, Money.zero));
    expect(board.days, List.filled(31, Money.zero));
    expect(board.categories, isEmpty);
  });

  test('W2: one definition for income, spending and savings', () async {
    for (final e in [
      entry(details: const Income('pay'), paise: 500000, account: 'bank'),
      entry(paise: 30000),
      entry(paise: 1000, details: const Expense('books')),
      entry(paise: 10000, details: const Refund('snacks')),
      entry(paise: 77700, details: const Transfer('card')),
      entry(paise: 999, on: '2026-06-30'),
    ]) {
      await data.add(e);
    }
    final board = await read();
    expect(board.income, const Money(500000));
    expect(board.spending, const Money(21000));
    expect(board.savings, const Money(479000));
    expect(board.totalBalance, const Money(95000 + 500000 - 21000 - 999));
    expect(
      [for (final c in board.categories) (c.category.id, c.amount.paise)],
      [('snacks', 20000), ('books', 1000)],
    );
    expect(board.days[19], const Money(21000));
    expect(board.recent, hasLength(5));
    expect(board.firstMonth, YearMonth(2026, 6));
    expect((await read(YearMonth(2026, 6))).spending, const Money(999));
  });

  test('C4: paying a credit card is no spending', () async {
    // The purchase counts once, on the day it was made.
    await data.add(entry(account: 'card', paise: 3000));
    await data.add(
      entry(details: const Transfer('card'), account: 'bank', paise: 8000),
    );
    expect((await read()).spending, const Money(3000));
    expect((await read()).income, Money.zero);
    // It owed ₹50.00 before the purchase.
    expect(await data.balances(), {'wallet': 100000, 'bank': -8000, 'card': 0});
  });

  test('W3: the first day counts, and the first day after does not', () async {
    await data.db.customStatement(
      'UPDATE app_settings SET month_start_day = 25',
    );
    for (final (day, paise) in [
      ('2026-07-24', 1),
      ('2026-07-25', 10),
      ('2026-08-24', 100),
      ('2026-08-25', 1000),
    ]) {
      await data.add(entry(on: day, paise: paise));
    }
    expect((await read()).spending, const Money(110));
    expect((await read()).days, hasLength(31));
    expect((await read(YearMonth(2026, 6))).spending, const Money(1));
  });

  test('A8: a month outside of the entries becomes the nearest one', () async {
    await data.add(entry(on: '2026-05-05'));
    expect((await read(YearMonth(2020, 1))).month, YearMonth(2026, 5));
    expect((await read(YearMonth(2030, 1))).month, YearMonth(2026, 7));
  });

  test('A8: an entry in the future does not move the months', () async {
    await data.add(entry(on: '2027-05-05'));
    final board = await read();
    expect(
      (board.firstMonth, board.month),
      (YearMonth(2026, 7), YearMonth(2026, 7)),
    );
  });

  test('A1: archived accounts with a balance are counted', () async {
    final wallet = (await data.accounts.balances())
        .firstWhere((b) => b.account.id == 'wallet')
        .account;
    ok(await data.accounts.save(wallet.withArchivedAt(testNow())));
    final board = await read();
    expect(board.archivedWithBalance, 1);
    expect(board.totalBalance, const Money(95000));
  });

  test('all figures of one emission agree with each other', () async {
    final seen = <DashboardData>[];
    final sub = data.dashboard.watch().listen(seen.add);
    addTearDown(sub.cancel);
    for (var i = 0; i < 30; i++) {
      await data.add(entry(paise: 100));
    }
    await pumpEventQueue();
    expect(seen.last.spending, const Money(3000));
    for (final board in seen) {
      final fromDays = board.days.fold(Money.zero, (a, b) => a + b);
      final fromCategories = board.categories.fold(
        Money.zero,
        (sum, c) => sum + c.amount,
      );
      expect(fromDays, board.spending);
      expect(fromCategories, board.spending);
      expect(board.totalBalance, const Money(95000) - board.spending);
    }
  });

  test('at midnight, a new subscription has the new month', () async {
    var now = DateTime(2026, 7, 31, 23, 59);
    final board = DriftDashboardRepository(
      data.db,
      data.accounts,
      data.categories,
      data.transactions,
      data.budgets,
      () => now,
    );
    expect((await board.watch().first).month, YearMonth(2026, 7));
    now = DateTime(2026, 8);
    expect((await board.watch().first).month, YearMonth(2026, 8));
  });
}
