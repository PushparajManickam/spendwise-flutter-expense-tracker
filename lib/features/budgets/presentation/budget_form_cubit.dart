import 'dart:async';

import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/notifications.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/domain/budget_repository.dart';
import 'package:spendwise/features/budgets/domain/remove_budget.dart';
import 'package:spendwise/features/budgets/domain/set_budget_limit.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/models/year_month.dart';

/// Adds a budget or changes its limit. Without an id it is a new one.
class BudgetFormCubit(
  final BudgetRepository _repository,
  final SetBudgetLimit _save,
  final RemoveBudget _remove,
  final Notifications _notifications,
  final String? _id,
) extends DraftCubit<BudgetDraft> {
  Budget? _original;

  /// Only months from this one on can change.
  late YearMonth currentMonth;

  bool get isNew => _id == null;

  @override
  Future<BudgetDraft?> load() async {
    currentMonth = await _repository.currentMonth();
    if (_id case final id?) {
      final budget = _original = await _repository.find(id);
      if (budget == null) return null;
      return BudgetDraft(
        month: currentMonth,
        isOverall: budget.categoryId == null,
        categoryId: budget.categoryId,
        amountText: budget.limitIn(currentMonth)?.asInput ?? '',
      );
    }
    final overall = await _repository.findFor(null);
    return BudgetDraft(
      month: currentMonth,
      // The second budget is nearly always one for a category.
      isOverall: overall == null || !isActive(overall, currentMonth),
    );
  }

  @override
  Set<Enum> check(BudgetDraft draft) => _save.check(draft);

  @override
  Future<Result<void>> save(BudgetDraft draft) async {
    final result = await _save(draft, original: _original);
    // Now there is something to warn about. The page need not wait.
    if (result is Ok && isNew) unawaited(_notifications.askPermission());
    return result;
  }

  Future<void> remove() =>
      run(() => _remove(_original!), done: DraftStatus.deleted);
}
