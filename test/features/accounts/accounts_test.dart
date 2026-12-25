import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/constants/built_in_categories.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/domain/correct_balance.dart';
import 'package:spendwise/features/accounts/domain/save_account.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';

import '../../support/entries.dart';

Matcher failsWith<T extends Failure>() =>
    isA<Err<void>>().having((e) => e.failure, 'failure', isA<T>());

void main() {
  late TestData data;
  late SaveAccount save;
  late CorrectBalance correct;
  setUp(() async {
    data = TestData();
    await data.fill();
    save = SaveAccount(data.accounts, testNow, () => 'new');
    correct = CorrectBalance(
      data.accounts,
      data.transactions,
      testNow,
      () => 'fix',
    );
  });
  tearDown(() => data.db.close());

  Future<Account> read(String id) async => (await data.accounts.balances())
      .firstWhere((b) => b.account.id == id)
      .account;

  for (final type in AccountType.values) {
    test('C1: an account of the type ${type.name} is stored', () async {
      ok(await save(AccountDraft(name: ' My one ', type: type)));
      final account = await read('new');
      expect((account.name, account.type), ('My one', type));
      expect(account.openingBalance, Money.zero);
    });
  }

  test('C1: "I owe" becomes a balance below zero', () async {
    ok(
      await save(
        const AccountDraft(
          name: 'Loan',
          type: AccountType.loan,
          amountText: '500',
          owes: true,
        ),
      ),
    );
    expect((await data.balances())['new'], -50000);
  });

  test('W6: all problems are reported together', () async {
    expect(
      await save(const AccountDraft(amountText: 'x')),
      isA<Err<void>>().having(
        (e) => (e.failure as InvalidInput).problems,
        'problems',
        {NameProblem.missing, AmountProblem.invalid},
      ),
    );
  });

  test('C2: two active accounts cannot have the same name', () async {
    const again = AccountDraft(name: 'wallet');
    expect(await save(again), failsWith<AlreadyExists>());
    final wallet = await read('wallet');
    ok(await data.accounts.save(wallet.withArchivedAt(testNow())));
    ok(await save(again));
    // Now the old one cannot come back under its name.
    expect(await data.accounts.save(wallet), failsWith<AlreadyExists>());
  });

  test('C2: accounts are sorted by name, without regard to case', () async {
    ok(await save(const AccountDraft(name: 'bonds')));
    expect(
      [for (final b in await data.accounts.balances()) b.account.name],
      ['Bank', 'bonds', 'Card', 'Wallet'],
    );
  });

  test('C6: an account with entries cannot be deleted', () async {
    await data.add(entry(details: const Transfer('bank')));
    for (final id in ['wallet', 'bank']) {
      expect(await data.accounts.isUsed(id), isTrue);
      expect(await data.accounts.delete(id), failsWith<StillInUse>());
    }
    expect(await data.accounts.isUsed('card'), isFalse);
    ok(await data.accounts.delete('card'));
    expect((await data.balances()).keys, ['bank', 'wallet']);
  });

  group('C7: correcting a balance', () {
    for (final (typed, owes, details, paise) in [
      ('900', false, const Expense(correctionExpenseId), 10000),
      ('1,000.01', false, const Income(correctionIncomeId), 1),
      ('10', true, const Expense(correctionExpenseId), 101000),
    ]) {
      test('to ${owes ? 'a debt of ' : ''}$typed adds one entry', () async {
        ok(await correct('wallet', (amountText: typed, owes: owes)));
        final added = (await data.transactions.find('fix'))!;
        expect((added.details, added.amount.paise), (details, paise));
        expect(
          (await data.balances())['wallet'],
          readAmount(typed).money!.paise * (owes ? -1 : 1),
        );
      });
    }

    test('to the same balance adds nothing', () async {
      ok(await correct('wallet', (amountText: '1000', owes: false)));
      expect(
        await data.transactions.list(const TransactionFilter(), limit: 9),
        isEmpty,
      );
    });

    test('a wrong amount is refused', () async {
      expect(
        await correct('wallet', (amountText: '', owes: false)),
        failsWith<InvalidInput>(),
      );
    });

    test('a difference above the limit of one entry is refused', () async {
      ok(await correct('bank', (amountText: '9999999999.99', owes: true)));
      expect(
        await correct('bank', (amountText: '9999999999.99', owes: false)),
        failsWith<InvalidInput>(),
      );
    });
  });
}
