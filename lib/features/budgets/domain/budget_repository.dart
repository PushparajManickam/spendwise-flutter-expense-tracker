import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/shared/models/year_month.dart';

abstract interface class BudgetRepository {
  /// The budgets of the current month, and again after every change.
  Stream<BudgetMonth> watchCurrent();

  /// Any month, once. No month means today's.
  Future<BudgetMonth> read({YearMonth? month});

  /// Null when the budget does not exist (any more).
  Stream<BudgetHistory?> watchHistory(String id);

  Future<Budget?> find(String id);

  /// The budget of a category, or the one for everything. It can have ended.
  Future<Budget?> findFor(String? categoryId);

  /// The month of today. It depends on the settings.
  Future<YearMonth> currentMonth();

  /// Adds it with its limits, or replaces the one with the same id.
  Future<Result<void>> save(Budget budget);

  Future<Result<void>> delete(String id);

  /// Ok(false) means that this warning was already given in this month.
  Future<Result<bool>> recordAlert(
    String budgetId,
    YearMonth month,
    int threshold,
  );
}
