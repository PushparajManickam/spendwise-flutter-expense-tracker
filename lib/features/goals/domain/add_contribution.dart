import 'package:equatable/equatable.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/domain/goal_repository.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';

/// What the form holds.
final class const ContributionDraft({
  required final CalendarDate date,
  final String amountText = '',

  /// Where the money comes from. Only for a goal with an account.
  final String? fromAccountId,
}) extends Equatable {
  ContributionDraft copyWith({
    CalendarDate? date,
    String? amountText,
    String? fromAccountId,
  }) => ContributionDraft(
    date: date ?? this.date,
    amountText: amountText ?? this.amountText,
    fromAccountId: fromAccountId ?? this.fromAccountId,
  );

  @override
  List<Object?> get props => [date, amountText, fromAccountId];
}

/// Money for a goal. With an account it really moves there, as a transfer.
/// Without one it is only noted.
final class const AddContribution(
  final GoalRepository _goals,
  final TransactionRepository _transactions,
  final Clock _now,
  final String Function() _newId,
) {
  /// All problems at once. They are the ones of an entry.
  Set<Enum> check(ContributionDraft draft, SavingsGoal goal) {
    final (:money, :problem) = readAmount(draft.amountText);
    return {
      ?problem,
      if (money == Money.zero) TransactionProblem.amountZero,
      if (CalendarDate.of(_now()) < draft.date) TransactionProblem.dateInFuture,
      if (goal.accountId case final to?) ...{
        if (draft.fromAccountId == null) TransactionProblem.accountMissing,
        if (draft.fromAccountId == to) TransactionProblem.sameAccount,
      },
    };
  }

  Future<Result<void>> call(ContributionDraft draft, SavingsGoal goal) async {
    final problems = check(draft, goal);
    if (problems.isNotEmpty) return Err(InvalidInput(problems));
    final amount = readAmount(draft.amountText).money!;
    if (goal.accountId case final to?) {
      return await _transactions.save(
        Transaction(
          id: _newId(),
          details: Transfer(to, goalId: goal.id),
          amount: amount,
          date: draft.date,
          accountId: draft.fromAccountId!,
          createdAt: _now(),
        ),
      );
    }
    return await _goals.saveContribution(
      GoalContribution(
        id: _newId(),
        goalId: goal.id,
        amount: amount,
        date: draft.date,
        createdAt: _now(),
      ),
    );
  }
}
