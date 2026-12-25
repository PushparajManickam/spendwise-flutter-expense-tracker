import 'package:equatable/equatable.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/year_month.dart';

typedef CategoryTotal = ({Category category, Money amount});

/// Everything on the dashboard, read at one moment. So all figures agree.
final class const DashboardData({
  required final YearMonth month,
  required final DateRange dates,

  /// The months a user can switch to: from the oldest entry to today.
  required final YearMonth firstMonth,
  required final YearMonth currentMonth,

  /// Always today's figure, whichever month is shown.
  required final Money totalBalance,

  /// Archived accounts that still have a balance.
  required final int archivedWithBalance,
  required final Money income,
  required final Money spending,

  /// Spending of each category, largest first.
  required final List<CategoryTotal> categories,

  /// Spending of each day of the month.
  required final List<Money> days,
  required final List<TransactionItem> recent,
  required final BudgetMonth budgets,
}) extends Equatable {
  Money get savings => income - spending;

  @override
  List<Object?> get props => [
    month,
    dates,
    firstMonth,
    currentMonth,
    totalBalance,
    archivedWithBalance,
    income,
    spending,
    categories,
    days,
    recent,
    budgets,
  ];
}

abstract interface class DashboardRepository {
  /// Again after every change. No month means today's.
  Stream<DashboardData> watch({YearMonth? month});
}
