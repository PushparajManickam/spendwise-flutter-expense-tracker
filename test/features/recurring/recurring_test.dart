import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/new_id.dart';
import 'package:spendwise/features/recurring/domain/create_due_transactions.dart';
import 'package:spendwise/features/recurring/domain/due_reminders.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/recurring/domain/save_recurring.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

import '../../support/entries.dart';

void main() {
  CalendarDate day(String iso) => CalendarDate.parse(iso);

  group('due dates', () {
    List<String> first(String start, Frequency frequency, int count) => [
      for (final date in occurrences(day(start), frequency).take(count))
        date.iso,
    ];

    test('F1: the 31st becomes the last day and comes back', () {
      expect(first('2027-01-31', Frequency.monthly, 5), [
        '2027-01-31',
        '2027-02-28',
        '2027-03-31',
        '2027-04-30',
        '2027-05-31',
      ]);
    });

    test('F1: 29 February comes back in a leap year', () {
      expect(first('2028-02-29', Frequency.yearly, 5), [
        '2028-02-29',
        '2029-02-28',
        '2030-02-28',
        '2031-02-28',
        '2032-02-29',
      ]);
    });

    test('F1: days and weeks go over the end of a year', () {
      expect(first('2026-12-31', Frequency.daily, 2), [
        '2026-12-31',
        '2027-01-01',
      ]);
      expect(first('2026-12-28', Frequency.weekly, 2), [
        '2026-12-28',
        '2027-01-04',
      ]);
    });
  });

  RecurringItem item(RecurringTransaction plan) =>
      (recurring: plan, accountName: '', toAccountName: null, category: null);

  test('F3: the next 30 days, soonest first, without waiting entries', () {
    final coming = comingUp([
      item(plan()),
      item(plan(frequency: Frequency.weekly, start: '2026-07-20')),
      item(plan(start: '2026-08-28')),
      item(plan(start: '2026-08-05', end: '2026-08-05')),
    ], today: testToday);
    expect(
      [for (final payment in coming) payment.dueOn.iso],
      [
        '2026-08-01',
        '2026-08-03',
        '2026-08-05',
        '2026-08-10',
        '2026-08-17',
        '2026-08-24',
      ],
    );
  });

  group('F3: reminders', () {
    test('the day before at the chosen time, never in the past', () {
      final reminders = dueReminders(
        [
          // Its reminder would have been today at 9:00. It is 9:30.
          item(plan(id: 'late', start: '2026-07-29', remind: true)),
          item(plan(remind: true, end: '2026-09-30')),
          item(plan(id: 'quiet')),
          item(plan(id: 'daily', frequency: Frequency.daily, remind: true)),
        ],
        now: testNow(),
        minute: 540,
        limit: 4,
      );
      expect(
        [for (final (:at, :payment) in reminders) (at, payment.dueOn.iso)],
        [
          (DateTime(2026, 7, 31, 9), '2026-08-01'),
          (DateTime(2026, 8, 28, 9), '2026-08-29'),
          (DateTime(2026, 8, 31, 9), '2026-09-01'),
          (DateTime(2026, 9, 28, 9), '2026-09-29'),
        ],
      );
    });

    test('at most 50, the nearest ones', () {
      final reminders = dueReminders(
        [
          for (var i = 0; i < 3; i++)
            item(plan(id: '$i', frequency: Frequency.weekly, remind: true)),
        ],
        now: testNow(),
        minute: 0,
      );
      expect(reminders, hasLength(50));
      expect(reminders.last.payment.dueOn.iso, '2026-11-21');
    });
  });

  group('with a database', () {
    late TestData data;
    late SaveRecurring save;
    late DateTime now;
    setUp(() async {
      data = TestData();
      addTearDown(data.db.close);
      await data.fill();
      now = testNow();
      save = SaveRecurring(data.recurring, () => now, newId);
    });

    Future<List<String>> dates() async => [
      for (final item in await data.transactions.list(
        const TransactionFilter(),
        limit: 1000,
      ))
        item.transaction.date.iso,
    ].reversed.toList();

    Future<RecurringTransaction> stored([String id = 'rent']) async =>
        (await data.recurring.find(id))!;

    test(
      'F1: each due date creates one entry, however often it runs',
      () async {
        ok(
          await data.recurring.save(
            plan(frequency: Frequency.daily, start: '2026-07-29'),
            testToday,
          ),
        );
        expect(await dates(), isEmpty);
        for (var i = 0; i < 3; i++) {
          ok(await data.recurring.createDue(day('2026-07-31')));
        }
        expect(await dates(), ['2026-07-29', '2026-07-30', '2026-07-31']);
        expect((await stored()).nextDue, day('2026-08-01'));
        expect((await data.balances())['wallet'], 100000 - 3 * 25000);
        final entry = (await data.transactions.list(
          const TransactionFilter(),
          limit: 1,
        )).single.transaction;
        expect(entry.note, 'Rent');
        expect(entry.source, (recurringId: 'rent', dueOn: day('2026-07-31')));
      },
    );

    test('F2: a transfer changes both accounts', () async {
      ok(
        await data.recurring.save(
          plan(details: const Transfer('bank'), start: '2026-07-28'),
          testToday,
        ),
      );
      final balances = await data.balances();
      expect(balances['wallet'], 75000);
      expect(balances['bank'], 25000);
    });

    test(
      'F1: the last date is the last one, then the plan has ended',
      () async {
        ok(
          await data.recurring.save(
            plan(start: '2026-05-31', end: '2026-07-31'),
            testToday,
          ),
        );
        ok(await data.recurring.createDue(day('2027-01-01')));
        expect(await dates(), ['2026-05-31', '2026-06-30', '2026-07-31']);
        expect((await stored()).nextDue, isNull);
        expect(await data.recurring.countDue(day('2030-01-01')), 0);
      },
    );

    test('an entry that the user deletes does not come back', () async {
      ok(await data.recurring.save(plan(start: '2026-07-01'), testToday));
      final entry = (await data.transactions.list(
        const TransactionFilter(),
        limit: 1,
      )).single.transaction;
      ok(await data.transactions.delete(entry.id));
      ok(await data.recurring.createDue(testToday));
      expect(await dates(), isEmpty);
      // The undo brings all of it back, also where it came from.
      await data.add(entry);
      expect(await data.transactions.find(entry.id), entry);
    });

    test('editing a created entry keeps its due date', () async {
      ok(await data.recurring.save(plan(start: '2026-07-01'), testToday));
      final entry = (await data.transactions.list(
        const TransactionFilter(),
        limit: 1,
      )).single.transaction;
      final change = SaveTransaction(data.transactions, testNow, newId);
      ok(
        await change(
          TransactionDraft.of(entry).copyWith(date: day('2026-07-03')),
          original: entry,
        ),
      );
      final now = (await data.transactions.find(entry.id))!;
      expect(now.date.iso, '2026-07-03');
      expect(now.source, entry.source);
    });

    test('deleting a plan keeps its entries', () async {
      ok(await data.recurring.save(plan(start: '2026-07-01'), testToday));
      ok(await data.recurring.delete('rent'));
      final entry = (await data.transactions.list(
        const TransactionFilter(),
        limit: 1,
      )).single.transaction;
      expect(entry.source, (recurringId: null, dueOn: day('2026-07-01')));
    });

    test(
      'a created entry does not change the account a form begins with',
      () async {
        await data.add(entry(account: 'bank', at: 1));
        ok(await data.recurring.save(plan(start: '2026-07-01'), testToday));
        expect(await data.transactions.lastUsedAccountId(), 'bank');
      },
    );

    RecurringDraft draft({
      String start = '2026-08-01',
      Frequency frequency = Frequency.monthly,
      String? end,
      bool remind = false,
    }) => RecurringDraft(
      entry: TransactionDraft(
        date: day(start),
        amountText: '250',
        accountId: 'wallet',
        expenseCategoryId: 'snacks',
      ),
      frequency: frequency,
      end: end == null ? null : day(end),
      remind: remind,
    );

    /// Saves a new plan and gives it back.
    Future<RecurringTransaction> add(RecurringDraft draft) async {
      ok(await save(draft));
      return (await data.recurring.watchAll().first).single.recurring;
    }

    test(
      'the first date can be in the past, and the form knows how many',
      () async {
        final past = draft(start: '2026-05-10');
        expect(save.dueNow(past), 3);
        await add(past);
        expect(await dates(), ['2026-05-10', '2026-06-10', '2026-07-10']);
      },
    );

    test('only a daily plan has no reminder', () async {
      final daily = await add(draft(frequency: Frequency.daily, remind: true));
      expect(daily.remind, isFalse);
      ok(await save(draft(remind: true), original: daily));
      expect((await stored(daily.id)).remind, isTrue);
    });

    test('all problems are found together', () async {
      final result = await save(
        RecurringDraft(
          entry: TransactionDraft(date: day('2026-08-01')),
          end: day('2026-07-31'),
        ),
      );
      expect(((result as Err).failure as InvalidInput).problems, {
        ...checkEntry(TransactionDraft(date: day('2026-08-01'))),
        RecurringProblem.endBeforeStart,
      });
    });

    group('a change counts for the future only:', () {
      test('another amount creates nothing again', () async {
        final old = await add(draft(start: '2026-05-10'));
        final edited = RecurringDraft.of(old).copyWith(
          entry: RecurringDraft.of(old).entry.copyWith(amountText: '300'),
        );
        expect(save.dueNow(edited, original: old), 0);
        ok(await save(edited, original: old));
        expect(await dates(), hasLength(3));
        expect((await stored(old.id)).nextDue, day('2026-08-10'));
      });

      test('another rhythm begins after today', () async {
        // Today, 28 July, has its entry already.
        final old = await add(draft(start: '2026-06-28'));
        ok(
          await save(
            draft(start: '2026-06-28', frequency: Frequency.daily),
            original: old,
          ),
        );
        expect(await dates(), ['2026-06-28', '2026-07-28']);
        expect((await stored(old.id)).nextDue, day('2026-07-29'));
      });

      test('a plan moved to today creates the entry of today', () async {
        final old = await add(draft());
        final edited = draft(start: '2026-07-28');
        expect(save.dueNow(edited, original: old), 1);
        ok(await save(edited, original: old));
        expect(await dates(), ['2026-07-28']);
      });

      test('a plan that has ended goes on without the gap', () async {
        final old = await add(draft(start: '2026-03-10', end: '2026-04-30'));
        expect(old.nextDue, isNull);
        ok(await save(draft(start: '2026-03-10'), original: old));
        expect(await dates(), ['2026-03-10', '2026-04-10']);
        expect((await stored(old.id)).nextDue, day('2026-08-10'));
      });

      test('back to an old rhythm never creates a date twice', () async {
        final old = await add(draft(start: '2026-07-28'));
        ok(await save(draft(start: '2026-07-27'), original: old));
        final moved = await stored(old.id);
        ok(await save(draft(start: '2026-07-28'), original: moved));
        expect(await dates(), ['2026-07-28']);
      });
    });

    test('more than 100 entries wait for a yes', () async {
      final create = CreateDueTransactions(data.recurring, () => now);
      ok(
        await data.recurring.save(plan(frequency: Frequency.daily), testToday),
      );
      now = DateTime(2026, 11, 8, 12); // 100 days
      expect(ok(await create()), 0);
      expect(await dates(), hasLength(100));
      now = DateTime(2027, 2, 17, 12); // 101 more
      expect(ok(await create()), 101);
      expect(await dates(), hasLength(100));
      expect(ok(await create(isConfirmed: true)), 0);
      expect(await dates(), hasLength(201));
    });

    test('if one entry fails, nothing is created', () async {
      ok(
        await data.recurring.save(
          plan(frequency: Frequency.daily, start: '2026-07-29'),
          testToday,
        ),
      );
      await data.db.customStatement(
        '''
CREATE TRIGGER fail BEFORE INSERT ON transactions
  WHEN NEW.occurred_on = '2026-07-31' BEGIN SELECT RAISE(ABORT, 'full'); END''',
      );
      expect(
        await data.recurring.createDue(day('2026-08-05')),
        isA<Err<void>>(),
      );
      expect(await dates(), isEmpty);
      expect((await stored()).nextDue, day('2026-07-29'));
    });
  });
}
