import 'package:equatable/equatable.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/domain/budget_repository.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';
import 'package:spendwise/shared/models/year_month.dart';

enum BudgetProblem {
  categoryMissing,
  alreadyExists,
  amountZero,

  /// The month has ended while the form was open.
  monthOver,
}

/// What the form holds.
final class const BudgetDraft({
  required final YearMonth month,

  /// For all spending. Then there is no category.
  final bool isOverall = true,
  final String? categoryId,
  final String amountText = '',
  final bool onlyThisMonth = false,
}) extends Equatable {
  BudgetDraft copyWith({
    YearMonth? month,
    bool? isOverall,
    String? categoryId,
    String? amountText,
    bool? onlyThisMonth,
  }) => BudgetDraft(
    month: month ?? this.month,
    isOverall: isOverall ?? this.isOverall,
    categoryId: categoryId ?? this.categoryId,
    amountText: amountText ?? this.amountText,
    onlyThisMonth: onlyThisMonth ?? this.onlyThisMonth,
  );

  @override
  List<Object?> get props => [
    month,
    isOverall,
    categoryId,
    amountText,
    onlyThisMonth,
  ];
}

/// Adds a budget or changes its limit. Months that are over never change.
final class const SetBudgetLimit(
  final BudgetRepository _repository,
  final Clock _now,
  final String Function() _newId,
) {
  /// What the form itself can see.
  Set<Enum> check(BudgetDraft draft) {
    final (:money, :problem) = readAmount(draft.amountText);
    return {
      ?problem,
      if (money == Money.zero) BudgetProblem.amountZero,
      if (!draft.isOverall && draft.categoryId == null)
        BudgetProblem.categoryMissing,
    };
  }

  /// [original] is the stored version when a budget is edited. Its category
  /// stays.
  Future<Result<void>> call(BudgetDraft draft, {Budget? original}) async {
    final problems = check(draft);
    if (problems.isNotEmpty) return Err(InvalidInput(problems));
    final current = await _repository.currentMonth();
    if (draft.month < current) {
      return const Err(InvalidInput({BudgetProblem.monthOver}));
    }
    var budget = original;
    if (budget == null) {
      final categoryId = draft.isOverall ? null : draft.categoryId;
      // One that was removed still has its history, so it goes on.
      budget = await _repository.findFor(categoryId);
      if (budget != null && isActive(budget, current)) {
        return const Err(InvalidInput({BudgetProblem.alreadyExists}));
      }
      budget ??= Budget(
        id: _newId(),
        categoryId: categoryId,
        limits: const [],
        createdAt: _now(),
      );
    }
    final BudgetDraft(:month, :onlyThisMonth) = draft;
    return await _repository.save(
      budget.withLimits([
        for (final old in budget.limits)
          if (old.month < month ||
              // Another amount for one later month stays. A later "from then
              // on" would undo this change.
              old.month != month && (onlyThisMonth || old.onlyThisMonth) ||
              // The usual amount stays below the one for this month alone.
              old.month == month && onlyThisMonth && !old.onlyThisMonth)
            old,
        BudgetLimit(
          month: month,
          onlyThisMonth: onlyThisMonth,
          limit: readAmount(draft.amountText).money,
        ),
      ]),
    );
  }
}

/// Whether it has a limit in [month] or will get one later.
bool isActive(Budget budget, YearMonth month) =>
    budget.limitIn(month) != null ||
    budget.limits.any((one) => month < one.month && one.limit != null);
