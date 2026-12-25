import 'package:equatable/equatable.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/percent.dart';
import 'package:spendwise/shared/models/year_month.dart';

/// An amount for one month only, or from a month on.
final class const BudgetLimit({
  required final YearMonth month,
  required final bool onlyThisMonth,

  /// Null ends the budget from [month] on.
  required final Money? limit,
}) extends Equatable {
  @override
  List<Object?> get props => [month, onlyThisMonth, limit];
}

/// A spending plan for one category, or for everything.
final class const Budget({
  required final String id,

  /// Null is the budget for all spending.
  required final String? categoryId,
  required final List<BudgetLimit> limits,
  required final DateTime createdAt,
}) extends Equatable {
  /// The amount for that month alone wins. Otherwise the latest one that had
  /// begun by then. Null means that there was no budget.
  Money? limitIn(YearMonth month) {
    BudgetLimit? latest;
    for (final one in limits) {
      if (one.onlyThisMonth) {
        if (one.month == month) return one.limit;
      } else if (one.month <= month &&
          (latest == null || latest.month < one.month)) {
        latest = one;
      }
    }
    return latest?.limit;
  }

  Budget withLimits(List<BudgetLimit> limits) => Budget(
    id: id,
    categoryId: categoryId,
    limits: limits,
    createdAt: createdAt,
  );

  @override
  List<Object?> get props => [id, categoryId, limits, createdAt];
}

enum BudgetLevel { fine, near, reached, over }

/// The one place that decides how a budget stands. It compares paise. The
/// rounded percentage is only for display, so ₹499.99 of ₹500.00 is 100% and
/// still not "reached".
final class const BudgetStatus({
  required final Money spent,
  required final Money limit,
}) extends Equatable {
  Money get remaining => limit - spent;
  int get percent => percentOf(spent.paise, limit.paise)!;

  BudgetLevel get level {
    if (spent.paise > limit.paise) return BudgetLevel.over;
    if (spent.paise == limit.paise) return BudgetLevel.reached;
    if (spent.paise * 100 >= limit.paise * 80) return BudgetLevel.near;
    return BudgetLevel.fine;
  }

  @override
  List<Object?> get props => [spent, limit];
}

typedef BudgetItem = ({
  Budget budget,

  /// Null for the budget for everything.
  CategoryLook? category,
  BudgetStatus status,
});

/// The budgets of one month: the one for everything first, then the ones with
/// the highest share used.
final class const BudgetMonth({
  required final YearMonth month,
  required final DateRange dates,
  required final List<BudgetItem> items,

  /// How much of the month is over, today included. Null for a month that is
  /// not the current one.
  required final int? passedPercent,
}) extends Equatable {
  @override
  List<Object?> get props => [month, dates, items, passedPercent];
}

typedef BudgetHistoryMonth = ({
  YearMonth month,
  DateRange dates,
  Money spent,

  /// The one that applied then. Null when there was no budget.
  Money? limit,
});

typedef BudgetHistory = ({
  Budget budget,
  CategoryLook? category,
  YearMonth currentMonth,

  /// The last 12 months, newest first.
  List<BudgetHistoryMonth> months,
});
