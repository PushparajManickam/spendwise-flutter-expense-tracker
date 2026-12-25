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

/// The user types what is really there. The app adds one visible entry for the
/// difference.
final class const CorrectBalance(
  final AccountRepository _accounts,
  final TransactionRepository _transactions,
  final Clock _now,
  final String Function() _newId,
) {
  Future<Result<void>> call(
    String accountId, {
    required String amountText,
    required bool owes,
  }) async {
    final typed = readAmount(amountText);
    if (typed.problem case final problem?) {
      return Err(InvalidInput({problem}));
    }
    final real = owes ? -typed.money! : typed.money!;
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
