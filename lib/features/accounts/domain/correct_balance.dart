import 'package:spendwise/core/constants/built_in_categories.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';

/// What the user typed as the real balance.
typedef BalanceDraft = ({String amountText, bool owes});

/// The user types what is really there. The app adds one visible entry for the
/// difference.
final class const CorrectBalance(
  final AccountRepository _accounts,
  final TransactionRepository _transactions,
  final Clock _now,
  final String Function() _newId,
) {
  Set<Enum> check(BalanceDraft draft) => {
    ?readAmount(draft.amountText).problem,
  };

  Future<Result<void>> call(String accountId, BalanceDraft draft) async {
    final problems = check(draft);
    if (problems.isNotEmpty) return Err(InvalidInput(problems));
    final typed = readAmount(draft.amountText).money!;
    final real = draft.owes ? -typed : typed;
    // Read now, because the balance on the screen can be older.
    final stored = (await _accounts.balances())
        .firstWhere((item) => item.account.id == accountId)
        .balance;
    final difference = real - stored;
    if (difference == Money.zero) return const Ok(null);
    final amount = difference.isNegative ? -difference : difference;
    if (amount.compareTo(Money.max) > 0) {
      return const Err(InvalidInput({AmountProblem.tooLarge}));
    }
    return await _transactions.save(
      Transaction(
        id: _newId(),
        details: difference.isNegative
            ? const Expense(correctionExpenseId)
            : const Income(correctionIncomeId),
        amount: amount,
        date: CalendarDate.of(_now()),
        accountId: accountId,
        createdAt: _now(),
      ),
    );
  }
}
