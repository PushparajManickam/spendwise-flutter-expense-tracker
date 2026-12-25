import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/goals/domain/add_contribution.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/domain/goal_repository.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/domain/usual_account.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

/// Adds money to a goal.
class ContributionFormCubit(
  final GoalRepository _repository,
  final TransactionRepository _transactions,
  final AccountRepository _accounts,
  final AddContribution _add,
  final Clock _now,
  final String _goalId,
) extends DraftCubit<ContributionDraft> {
  late SavingsGoal goal;

  CalendarDate get today => CalendarDate.of(_now());

  @override
  Future<ContributionDraft?> load() async {
    final detail = await _repository.detail(_goalId);
    if (detail == null) return null;
    goal = detail.progress.goal;
    final usual = goal.accountId == null
        ? null
        : await usualAccountId(_transactions, _accounts);
    return ContributionDraft(
      date: today,
      // Money cannot go from an account into the same one.
      fromAccountId: usual == goal.accountId ? null : usual,
    );
  }

  @override
  Set<Enum> check(ContributionDraft draft) => _add.check(draft, goal);

  @override
  Future<Result<void>> save(ContributionDraft draft) => _add(draft, goal);
}
