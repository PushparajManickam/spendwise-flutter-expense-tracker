import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';

import '../../support/entries.dart';

void main() {
  late TestData data;
  late SaveTransaction save;
  setUp(() async {
    data = TestData();
    await data.fill();
    save = SaveTransaction(data.transactions, testNow, () => 'new');
  });
  tearDown(() => data.db.close());

  final today = CalendarDate(2026, 7, 28);
  final good = TransactionDraft(
    date: today,
    amountText: '1,250.5',
    accountId: 'wallet',
    toAccountId: 'bank',
    incomeCategoryId: 'pay',
    expenseCategoryId: 'snacks',
    note: '  lunch ',
  );

  for (final (type, details) in [
    (TransactionType.expense, const Expense('snacks')),
    (TransactionType.income, const Income('pay')),
    (TransactionType.refund, const Refund('snacks')),
    (TransactionType.transfer, const Transfer('bank')),
  ]) {
    test('B8: a complete ${type.name} is stored', () async {
      ok(await save(good.copyWith(type: type)));
      final stored = (await data.transactions.find('new'))!;
      expect(stored.details, details);
      expect(stored.amount, const Money(125050));
      expect(stored.note, 'lunch');
    });
  }

  const transfer = TransactionType.transfer;
  for (final (name, draft, problems) in <(String, TransactionDraft, Set<Enum>)>[
    ('no amount', good.copyWith(amountText: ' '), {AmountProblem.missing}),
    ('letters', good.copyWith(amountText: '12a'), {AmountProblem.invalid}),
    ('a minus', good.copyWith(amountText: '-5'), {AmountProblem.invalid}),
    (
      'three decimals',
      good.copyWith(amountText: '1.234'),
      {AmountProblem.invalid},
    ),
    (
      'too much',
      good.copyWith(amountText: '10000000000'),
      {AmountProblem.tooLarge},
    ),
    (
      'zero',
      good.copyWith(amountText: '0.00'),
      {TransactionProblem.amountZero},
    ),
    (
      'tomorrow',
      good.copyWith(date: today.addDays(1)),
      {TransactionProblem.dateInFuture},
    ),
    (
      '1999',
      good.copyWith(date: CalendarDate(1999, 12, 31)),
      {TransactionProblem.dateTooOld},
    ),
    (
      'the same account twice',
      good.copyWith(type: transfer, toAccountId: 'wallet'),
      {TransactionProblem.sameAccount},
    ),
    (
      'a note that is too long',
      good.copyWith(note: 'x' * 501),
      {TransactionProblem.noteTooLong},
    ),
    (
      'an empty form, all at once',
      TransactionDraft(date: today),
      {
        AmountProblem.missing,
        TransactionProblem.accountMissing,
        TransactionProblem.categoryMissing,
      },
    ),
    (
      'an empty transfer',
      TransactionDraft(date: today, type: transfer),
      {
        AmountProblem.missing,
        TransactionProblem.accountMissing,
        TransactionProblem.toAccountMissing,
      },
    ),
  ]) {
    test('B9: $name is refused', () async {
      final result = await save(draft);
      expect(
        result,
        isA<Err<void>>().having(
          (e) => (e.failure as InvalidInput).problems,
          'problems',
          problems,
        ),
      );
      expect(await data.transactions.find('new'), isNull);
    });
  }

  test('W5: an entry with a future date can still be corrected', () async {
    final original = entry(on: '2027-01-01');
    await data.add(original);
    final draft = TransactionDraft.of(original);
    ok(await save(draft.copyWith(amountText: '1'), original: original));
    expect(
      await save(
        draft.copyWith(date: CalendarDate(2027, 1, 2)),
        original: original,
      ),
      isA<Err<void>>(),
    );
  });

  test(
    'B2: an edit keeps the id, the photos and the place in the list',
    () async {
      final original = entry(photos: ['a.jpg'], paise: 100001);
      await data.add(original);
      ok(await save(TransactionDraft.of(original), original: original));
      expect(await data.transactions.find(original.id), original);
    },
  );

  test('B6: the use case and the table agree on the longest note', () async {
    final note = '🙂' * Limits.noteLength;
    ok(await save(good.copyWith(note: note)));
    expect((await data.transactions.find('new'))!.note, note);
  });
}
