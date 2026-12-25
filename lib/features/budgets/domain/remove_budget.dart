import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/domain/budget_repository.dart';

/// Ends a budget from the current month on. Earlier months keep theirs.
final class const RemoveBudget(final BudgetRepository _repository) {
  Future<Result<void>> call(Budget budget) async {
    final current = await _repository.currentMonth();
    final past = [
      for (final one in budget.limits)
        if (one.month < current) one,
    ];
    // Nothing to remember.
    if (past.isEmpty) return await _repository.delete(budget.id);
    return await _repository.save(
      budget.withLimits([
        ...past,
        BudgetLimit(month: current, onlyThisMonth: false, limit: null),
      ]),
    );
  }
}
