import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/new_id.dart';
import 'package:spendwise/features/goals/domain/add_contribution.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/domain/save_goal.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';
import 'package:spendwise/shared/models/used_by.dart';

import '../../support/entries.dart';

void main() {
  late TestData data;
  late SaveGoal save;
  late AddContribution add;
  setUp(() async {
    data = TestData();
    addTearDown(data.db.close);
    await data.fill();
    save = SaveGoal(data.goals, testNow, newId);
    add = AddContribution(data.goals, data.transactions, testNow, newId);
  });

  Future<SavingsGoal> goal({String? account, String target = '100'}) async {
    ok(
      await save(
        GoalDraft(name: ' Trip ', targetText: target, accountId: account),
      ),
    );
    return (await data.goals.watchAll().first).single.goal;
  }

  ContributionDraft draft(String amount, {String? from}) => ContributionDraft(
    date: testToday,
    amountText: amount,
    fromAccountId: from,
  );

  Future<GoalDetail> detail(SavingsGoal goal) async =>
      (await data.goals.detail(goal.id))!;

  test('H3, H5, H6: progress, never less than zero remaining', () async {
    final trip = await goal();
    expect(trip.name, 'Trip');
    ok(await add(draft('99.99'), trip));
    var progress = (await detail(trip)).progress;
    expect(progress.remaining, const Money(1));
    expect(progress.isCompleted, isFalse);
    expect(progress.percent, 100);

    ok(await add(draft('50'), trip));
    progress = (await detail(trip)).progress;
    expect(progress.isCompleted, isTrue);
    expect(progress.remaining, Money.zero);
    expect(progress.percent, 150);
  });

  test('H4: without an account no balance changes', () async {
    final trip = await goal();
    final before = await data.balances();
    ok(await add(draft('40'), trip));
    expect(await data.balances(), before);
    expect((await detail(trip)).movements.single.isTransfer, isFalse);
  });

  test('H4: with an account the money moves there', () async {
    final trip = await goal(account: 'bank');
    ok(await add(draft('40', from: 'wallet'), trip));
    expect((await data.balances())['bank'], 4000);
    expect((await data.balances())['wallet'], 96000);
    final line = (await detail(trip)).movements.single;
    expect(line.isTransfer, isTrue);
    expect(line.amount, const Money(4000));
    // It is no spending.
    expect((await data.dashboard.watch().first).spending, Money.zero);
  });

  test(
    'H6: deleting a contribution opens the goal, the undo closes it',
    () async {
      final trip = await goal();
      ok(await add(draft('100'), trip));
      final id = (await detail(trip)).movements.single.id;
      final deleted = ok(await data.goals.deleteContribution(id));
      expect((await detail(trip)).progress.isCompleted, isFalse);
      ok(await data.goals.saveContribution(deleted));
      expect((await detail(trip)).progress.isCompleted, isTrue);
    },
  );

  test('an edited transfer still counts, unless it goes elsewhere', () async {
    final trip = await goal(account: 'bank');
    ok(await add(draft('40', from: 'wallet'), trip));
    final id = (await detail(trip)).movements.single.id;
    final change = SaveTransaction(data.transactions, testNow, newId);
    Future<void> edit(TransactionDraft Function(TransactionDraft) how) async {
      final entry = (await data.transactions.find(id))!;
      ok(await change(how(TransactionDraft.of(entry)), original: entry));
    }

    await edit((old) => old.copyWith(amountText: '60'));
    expect((await detail(trip)).progress.saved, const Money(6000));
    await edit((old) => old.copyWith(toAccountId: 'card'));
    expect((await detail(trip)).progress.saved, Money.zero);
  });

  test('deleting a goal keeps its transfers and deletes its notes', () async {
    final trip = await goal();
    ok(await add(draft('10'), trip));
    ok(
      await save(
        const GoalDraft(name: 'Trip', targetText: '100', accountId: 'bank'),
        original: trip,
      ),
    );
    final linked = (await detail(trip)).progress.goal;
    ok(await add(draft('40', from: 'wallet'), linked));
    expect((await detail(trip)).progress.saved, const Money(5000));
    final transfer = (await detail(trip)).movements
        .firstWhere((one) => one.isTransfer)
        .id;

    ok(await data.goals.delete(trip.id));
    expect(await data.goals.detail(trip.id), isNull);
    expect(
      (await data.transactions.find(transfer))!.details,
      const Transfer('bank'),
    );
    expect(await data.db.select(data.db.goalContributions).get(), isEmpty);
  });

  test('H1: all problems of the form together', () async {
    expect(save.check(const GoalDraft()), {
      NameProblem.missing,
      AmountProblem.missing,
    });
    final past = GoalDraft(
      name: 'Trip',
      targetText: '0',
      targetDate: CalendarDate.parse('2026-07-27'),
    );
    expect(save.check(past), {GoalProblem.targetZero, GoalProblem.dateInPast});
  });

  test('a target date that has passed may stay', () async {
    final trip = SavingsGoal(
      id: 'g',
      name: 'Trip',
      target: const Money(100),
      targetDate: CalendarDate.parse('2026-01-01'),
      createdAt: testNow(),
    );
    ok(await data.goals.save(trip));
    ok(
      await save(
        GoalDraft(name: 'Trip', targetText: '200', targetDate: trip.targetDate),
        original: trip,
      ),
    );
    expect((await detail(trip)).progress.goal.target, const Money(20000));
  });

  test('H4: a contribution follows the rules of an entry', () async {
    final trip = await goal(account: 'bank');
    final result = await add(
      ContributionDraft(
        date: testToday.addDays(1),
        amountText: '0',
        fromAccountId: 'bank',
      ),
      trip,
    );
    expect(((result as Err).failure as InvalidInput).problems, {
      TransactionProblem.amountZero,
      TransactionProblem.dateInFuture,
      TransactionProblem.sameAccount,
    });
    expect(add.check(draft('1'), trip), {TransactionProblem.accountMissing});
  });

  test(
    'the account of a goal stays active until the goal is archived',
    () async {
      final trip = await goal(account: 'bank');
      expect(await data.accounts.usedBy('bank'), [
        (kind: UserKind.goal, name: 'Trip'),
      ]);
      ok(await data.goals.save(trip.withArchivedAt(testNow())));
      expect(await data.accounts.usedBy('bank'), isEmpty);
      expect(await data.accounts.isUsed('bank'), isTrue);
    },
  );
}
