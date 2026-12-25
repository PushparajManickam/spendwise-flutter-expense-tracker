import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/budgets/domain/budget_repository.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/features/dashboard/domain/dashboard.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/year_month.dart';

final class const DriftDashboardRepository(
  final AppDatabase _db,
  final AccountRepository _accounts,
  final CategoryRepository _categories,
  final TransactionRepository _transactions,
  final BudgetRepository _budgets,
  final Clock _now,
) implements DashboardRepository {
  @override
  Stream<DashboardData> watch({YearMonth? month}) => _db.watchTogether({
    _db.transactions,
    _db.transactionPhotos,
    _db.accounts,
    _db.categories,
    _db.appSettings,
    _db.budgets,
    _db.budgetLimits,
  }, () => _read(month));

  /// Runs inside one database transaction, the other repositories too.
  Future<DashboardData> _read(YearMonth? chosen) async {
    final settings = await _db.select(_db.appSettings).getSingle();
    final startDay = settings.monthStartDay;
    YearMonth monthOf(CalendarDate date) =>
        YearMonth.containing(date, startDay: startDay);

    final current = monthOf(CalendarDate.of(_now()));
    final oldest = await _db.firstEntryDate().getSingle();
    var first = oldest == null ? current : monthOf(CalendarDate.parse(oldest));
    // An entry of a wrong clock can lie in the future.
    if (current < first) first = current;
    var month = chosen ?? current;
    if (month < first) month = first;
    if (current < month) month = current;

    final dates = month.range(startDay: startDay);
    final balances = await _accounts.balances();
    final totals = await _db
        .totalsByCategory(dates.from.iso, dates.until.iso)
        .get();
    Money total(String kind) => Money(
      totals
          .where((row) => row.kind == kind)
          .fold(0, (sum, row) => sum + row.totalMinor!),
    );
    final byId = {
      for (final category in await _categories.all()) category.id: category,
    };
    final byDay = {
      for (final row
          in await _db.spendingByDay(dates.from.iso, dates.until.iso).get())
        row.occurredOn: Money(row.totalMinor!),
    };

    return DashboardData(
      month: month,
      dates: dates,
      firstMonth: first,
      currentMonth: current,
      totalBalance: balances.fold(
        Money.zero,
        (sum, item) => sum + item.balance,
      ),
      archivedWithBalance: balances
          .where((i) => i.account.isArchived && i.balance != Money.zero)
          .length,
      income: total('income'),
      spending: total('expense'),
      categories: [
        for (final row in totals)
          if (row.kind == 'expense')
            (category: byId[row.categoryId]!, amount: Money(row.totalMinor!)),
      ]..sort((a, b) => b.amount.compareTo(a.amount)),
      days: [
        for (var day = dates.from; day < dates.until; day = day.addDays(1))
          byDay[day.iso] ?? Money.zero,
      ],
      recent: await _transactions.list(
        TransactionFilter(dates: dates),
        limit: 5,
      ),
      budgets: await _budgets.read(month: month),
    );
  }
}
