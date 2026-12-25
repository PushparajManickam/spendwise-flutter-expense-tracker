import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/new_id.dart';
import 'package:spendwise/features/accounts/domain/archive_account.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/domain/budget_alerts.dart';
import 'package:spendwise/features/budgets/domain/remove_budget.dart';
import 'package:spendwise/features/budgets/domain/set_budget_limit.dart';
import 'package:spendwise/features/categories/domain/archive_category.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/used_by.dart';
import 'package:spendwise/shared/models/year_month.dart';

import '../../support/entries.dart';

void main() {
  YearMonth month(String iso) => YearMonth.parse(iso);

  group('E4, E5: how a budget stands', () {
    BudgetStatus status(int spent, int limit) =>
        BudgetStatus(spent: Money(spent), limit: Money(limit));

    for (final (spent, level, percent, remaining) in [
      (0, BudgetLevel.fine, 0, 50000),
      (39999, BudgetLevel.fine, 80, 10001),
      (40000, BudgetLevel.near, 80, 10000),
      // Rounded it is 100%, but the limit is not reached.
      (49999, BudgetLevel.near, 100, 1),
      (50000, BudgetLevel.reached, 100, 0),
      (50001, BudgetLevel.over, 100, -1),
      (-2000, BudgetLevel.fine, 0, 52000),
    ]) {
      test('$spent of 50000 paise is ${level.name}', () {
        final one = status(spent, 50000);
        expect(one.level, level);
        expect(one.percent, percent);
        expect(one.remaining, Money(remaining));
      });
    }

    test('the largest limit does not overflow', () {
      expect(status(999999999999, 999999999999).level, BudgetLevel.reached);
    });
  });

  group('with a database', () {
    late TestData data;
    late SetBudgetLimit set;
    late RemoveBudget remove;
    setUp(() async {
      data = TestData();
      addTearDown(data.db.close);
      await data.fill();
      set = SetBudgetLimit(data.budgets, testNow, newId);
      remove = RemoveBudget(data.budgets);
    });

    BudgetDraft draft(
      String amount, {
      String? category = 'snacks',
      String from = '2026-07',
      bool only = false,
    }) => BudgetDraft(
      month: month(from),
      isOverall: category == null,
      categoryId: category,
      amountText: amount,
      onlyThisMonth: only,
    );

    Future<Budget> stored([String? category = 'snacks']) async =>
        (await data.budgets.findFor(category))!;

    /// A budget that began in January, as if the app were older.
    Future<Budget> old() async {
      ok(
        await data.budgets.save(
          Budget(
            id: 'old',
            categoryId: 'snacks',
            createdAt: testNow(),
            limits: [
              BudgetLimit(
                month: month('2026-01'),
                onlyThisMonth: false,
                limit: const Money(10000),
              ),
            ],
          ),
        ),
      );
      return await stored();
    }

    List<int?> limits(Budget budget, List<String> months) => [
      for (final one in months) budget.limitIn(month(one))?.paise,
    ];

    group('E3: a limit', () {
      test('from this month on never changes an earlier month', () async {
        ok(await set(draft('200'), original: await old()));
        expect(
          limits(await stored(), [
            '2025-12',
            '2026-01',
            '2026-06',
            '2026-07',
            '2027-07',
          ]),
          [null, 10000, 10000, 20000, 20000],
        );
      });

      test('only for one month, and then the usual one again', () async {
        ok(await set(draft('200', only: true), original: await old()));
        expect(limits(await stored(), ['2026-06', '2026-07', '2026-08']), [
          10000,
          20000,
          10000,
        ]);
      });

      test('can begin later, and an earlier change replaces that', () async {
        ok(await set(draft('300', from: '2026-10'), original: await old()));
        ok(
          await set(
            draft('900', from: '2026-12', only: true),
            original: await stored(),
          ),
        );
        expect(
          limits(await stored(), ['2026-09', '2026-10', '2026-12', '2027-01']),
          [10000, 30000, 90000, 30000],
        );
        ok(await set(draft('200', from: '2026-08'), original: await stored()));
        // December was chosen for itself, so it stays.
        expect(
          limits(await stored(), [
            '2026-07',
            '2026-08',
            '2026-10',
            '2026-12',
            '2027-01',
          ]),
          [10000, 20000, 20000, 90000, 20000],
        );
      });

      test(
        'a new usual amount replaces the special one of that month',
        () async {
          ok(await set(draft('200', only: true), original: await old()));
          ok(await set(draft('300'), original: await stored()));
          expect(limits(await stored(), ['2026-07', '2026-08']), [
            30000,
            30000,
          ]);
        },
      );

      test('cannot begin in a month that is over', () async {
        final before = await old();
        final result = await set(
          draft('200', from: '2026-06'),
          original: before,
        );
        expect(((result as Err).failure as InvalidInput).problems, {
          BudgetProblem.monthOver,
        });
        expect(await stored(), before);
      });
    });

    test(
      'E1, E2: one budget for everything and one for each category',
      () async {
        for (final category in [null, 'snacks', 'books']) {
          ok(await set(draft('100', category: category)));
          final again = await set(draft('200', category: category));
          expect(((again as Err).failure as InvalidInput).problems, {
            BudgetProblem.alreadyExists,
          });
        }
        expect((await data.budgets.read()).items, hasLength(3));
      },
    );

    test('an empty form names all problems', () async {
      expect(set.check(draft('0').copyWith(isOverall: false)), {
        BudgetProblem.amountZero,
      });
      expect(
        set.check(BudgetDraft(month: month('2026-07'), isOverall: false)),
        hasLength(2),
      );
    });

    group('removing', () {
      test('ends this month and keeps the past', () async {
        ok(await remove(await old()));
        expect(limits(await stored(), ['2026-06', '2026-07', '2026-08']), [
          10000,
          null,
          null,
        ]);
        expect((await data.budgets.read()).items, isEmpty);
        expect(
          (await data.budgets.read(month: month('2026-06'))).items,
          hasLength(1),
        );
      });

      test('and adding it again goes on with the same history', () async {
        ok(await remove(await old()));
        ok(await set(draft('500')));
        final again = await stored();
        expect(again.id, 'old');
        expect(limits(again, ['2026-06', '2026-07']), [10000, 50000]);
      });

      test('leaves nothing when there is no past', () async {
        ok(await set(draft('500')));
        ok(await remove(await stored()));
        expect(await data.budgets.findFor('snacks'), isNull);
      });
    });

    test('spending follows the months of the user, refunds lower it', () async {
      await data.db.customStatement(
        'UPDATE app_settings SET month_start_day = 25',
      );
      ok(await set(draft('100')));
      ok(await set(draft('300', category: null)));
      await data.add(entry(on: '2026-07-24', paise: 9999)); // the month before
      await data.add(entry(on: '2026-07-25', paise: 3000));
      await data.add(
        entry(on: '2026-07-28', paise: 1000, details: const Refund('snacks')),
      );
      await data.add(
        entry(on: '2026-07-28', paise: 500, details: const Expense('books')),
      );
      await data.add(entry(details: const Transfer('bank'), on: '2026-07-28'));
      await data.add(
        entry(details: const Income('pay'), on: '2026-07-28', paise: 1),
      );
      final now = await data.budgets.read();
      expect(now.month, month('2026-07'));
      expect(now.passedPercent, 13); // 4 of 31 days
      expect(
        [
          for (final item in now.items)
            (item.category?.name, item.status.spent),
        ],
        [(null, const Money(2500)), ('Snacks', const Money(2000))],
      );
    });

    test('all first, then the highest share, on the dashboard too', () async {
      ok(await set(draft('1000')));
      ok(await set(draft('100', category: 'books')));
      ok(await set(draft('5000', category: null)));
      await data.add(entry(paise: 20000));
      await data.add(entry(paise: 5000, details: const Expense('books')));
      List<String?> names(BudgetMonth month) => [
        for (final item in month.items) item.category?.name,
      ];
      expect(names(await data.budgets.read()), [null, 'Books', 'Snacks']);
      expect(names((await data.dashboard.watch().first).budgets), [
        null,
        'Books',
        'Snacks',
      ]);
    });

    test('E7: 12 months, each with its own limit', () async {
      final budget = await old();
      ok(await set(draft('200'), original: budget));
      await data.add(entry(on: '2026-06-10', paise: 4000));
      final history = (await data.budgets.watchHistory('old').first)!;
      expect(history.months, hasLength(12));
      expect(history.months.first.limit, const Money(20000));
      expect(history.months[1].limit, const Money(10000));
      expect(history.months[1].spent, const Money(4000));
      expect(history.months.last.month, month('2025-08'));
      expect(history.months.last.limit, isNull);
      expect(await data.budgets.watchHistory('nowhere').first, isNull);
    });

    group('E6: warnings', () {
      late CheckBudgetAlerts check;
      setUp(() => check = CheckBudgetAlerts(data.budgets));

      Future<List<int>> alerts() async => [
        for (final alert in await check(await data.budgets.read()))
          alert.threshold,
      ];

      test('80% and 100% come once each', () async {
        ok(await set(draft('100')));
        await data.add(entry(paise: 7999));
        expect(await alerts(), isEmpty);
        await data.add(entry(id: 'b', paise: 1));
        expect(await alerts(), [80]);
        expect(await alerts(), isEmpty);
        await data.add(entry(id: 'c', paise: 2000));
        expect(await alerts(), [100]);
        // Down and up again is no news.
        ok(await data.transactions.delete('c'));
        expect(await alerts(), isEmpty);
        await data.add(entry(paise: 5000));
        expect(await alerts(), isEmpty);
      });

      test('one purchase over both gives only the 100%', () async {
        ok(await set(draft('100')));
        await data.add(entry(id: 'big', paise: 15000));
        expect(await alerts(), [100]);
        ok(await data.transactions.delete('big'));
        await data.add(entry(paise: 8500));
        expect(await alerts(), isEmpty);
      });

      test('an entry in an older month warns nobody', () async {
        final budget = await old();
        final warned = <BudgetAlert>[];
        final watching = check.watch().listen(warned.addAll);
        addTearDown(watching.cancel);
        await data.add(entry(on: '2026-06-10', paise: 99999));
        await pumpEventQueue();
        expect(warned, isEmpty);
        await data.add(entry(paise: 9000));
        await pumpEventQueue();
        expect(warned.single.item.budget, budget);
      });

      test('a new month warns again', () async {
        final budget = await old();
        Future<bool> record(String iso) async {
          final result = await data.budgets.recordAlert(
            budget.id,
            month(iso),
            80,
          );
          return ok<bool>(result);
        }

        expect(await record('2026-07'), isTrue);
        expect(await record('2026-07'), isFalse);
        expect(await record('2026-08'), isTrue);
      });
    });

    test('a category stays active while its budget needs it', () async {
      final archive = ArchiveCategory(data.categories, testNow);
      final snacks = (await data.categories.all()).firstWhere(
        (category) => category.id == 'snacks',
      );
      ok(await set(draft('100', from: '2026-09', only: true)));
      expect(await data.categories.usedBy('snacks'), [
        (kind: UserKind.budget, name: 'Snacks'),
      ]);
      expect(await archive(snacks), isA<Err<void>>());
      ok(await remove(await stored()));
      ok(await archive(snacks));
      final archived = (await data.categories.all()).firstWhere(
        (category) => category.id == 'snacks',
      );
      expect(archived.isArchived, isTrue);
      ok(await archive(archived));
    });

    test('a budget that has ended lets its category go', () async {
      ok(await remove(await old()));
      expect(await data.categories.usedBy('snacks'), isEmpty);
      // It still has a history, so it cannot be deleted.
      expect(await data.categories.isUsed('snacks'), isTrue);
    });

    test('an account that nothing needs can be archived', () async {
      final wallet = (await data.accounts.balances()).first.account;
      ok(await ArchiveAccount(data.accounts, testNow)(wallet));
    });
  });
}
