import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/domain/budget_repository.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/percent.dart';
import 'package:spendwise/shared/models/year_month.dart';

final class const DriftBudgetRepository(
  final AppDatabase _db,
  final CategoryRepository _categories,
  final Clock _now,
) implements BudgetRepository {
  Stream<T> _watch<T>(Future<T> Function() read) => _db.watchTogether({
    _db.budgets,
    _db.budgetLimits,
    _db.transactions,
    _db.categories,
    _db.appSettings,
  }, read);

  @override
  Stream<BudgetMonth> watchCurrent() => _watch(read);

  Future<int> _startDay() async =>
      (await _db.select(_db.appSettings).getSingle()).monthStartDay;

  CalendarDate get _today => CalendarDate.of(_now());

  @override
  Future<YearMonth> currentMonth() async =>
      YearMonth.containing(_today, startDay: await _startDay());

  /// The spending of each category, and of everything under null.
  Future<Map<String?, Money>> _spending(DateRange dates) async {
    final rows = await _db
        .totalsByCategory(dates.from.iso, dates.until.iso)
        .get();
    final spending = <String?, Money>{null: Money.zero};
    for (final row in rows) {
      if (row.kind != 'expense') continue;
      final amount = Money(row.totalMinor!);
      spending[row.categoryId] = amount;
      spending[null] = spending[null]! + amount;
    }
    return spending;
  }

  Future<Map<String, CategoryLook>> _looks() async => {
    for (final category in await _categories.all()) category.id: category.look,
  };

  Future<List<Budget>> _budgets() async {
    final limits = <String, List<BudgetLimit>>{};
    for (final row in await _db.select(_db.budgetLimits).get()) {
      (limits[row.budgetId] ??= []).add(
        BudgetLimit(
          month: YearMonth.parse(row.month),
          onlyThisMonth: row.onlyThisMonth == 1,
          limit: row.limitMinor == null ? null : Money(row.limitMinor!),
        ),
      );
    }
    return [
      for (final row in await _db.select(_db.budgets).get())
        Budget(
          id: row.id,
          categoryId: row.categoryId,
          limits: limits[row.id] ?? const [],
          createdAt: DateTime.fromMillisecondsSinceEpoch(
            row.createdAt,
            isUtc: true,
          ),
        ),
    ];
  }

  @override
  Future<BudgetMonth> read({YearMonth? month}) async {
    final startDay = await _startDay();
    final current = YearMonth.containing(_today, startDay: startDay);
    final shown = month ?? current;
    final dates = shown.range(startDay: startDay);
    final spending = await _spending(dates);
    final looks = await _looks();
    return BudgetMonth(
      month: shown,
      dates: dates,
      passedPercent: shown == current
          ? percentOf(
              dates.from.daysUntil(_today) + 1,
              dates.from.daysUntil(dates.until),
            )
          : null,
      items: [
        for (final budget in await _budgets())
          if (budget.limitIn(shown) case final limit?)
            (
              budget: budget,
              category: looks[budget.categoryId],
              status: BudgetStatus(
                spent: spending[budget.categoryId] ?? Money.zero,
                limit: limit,
              ),
            ),
      ]..sort(_byImportance),
    );
  }

  static int _byImportance(BudgetItem a, BudgetItem b) {
    if (a.category == null) return -1;
    if (b.category == null) return 1;
    final byShare = b.status.percent.compareTo(a.status.percent);
    return byShare != 0
        ? byShare
        : a.category!.name.compareTo(b.category!.name);
  }

  @override
  Stream<BudgetHistory?> watchHistory(String id) => _watch(() async {
    final budget = await find(id);
    if (budget == null) return null;
    final startDay = await _startDay();
    final current = YearMonth.containing(_today, startDay: startDay);
    final months = <BudgetHistoryMonth>[];
    for (var back = 0; back < 12; back++) {
      final month = current.addMonths(-back);
      final dates = month.range(startDay: startDay);
      months.add((
        month: month,
        dates: dates,
        spent: (await _spending(dates))[budget.categoryId] ?? Money.zero,
        limit: budget.limitIn(month),
      ));
    }
    return (
      budget: budget,
      category: (await _looks())[budget.categoryId],
      currentMonth: current,
      months: months,
    );
  });

  @override
  Future<Budget?> find(String id) async =>
      (await _budgets()).where((budget) => budget.id == id).firstOrNull;

  @override
  Future<Budget?> findFor(String? categoryId) async => (await _budgets())
      .where((budget) => budget.categoryId == categoryId)
      .firstOrNull;

  @override
  Future<Result<void>> save(Budget budget) => guard(
    () => _db.transaction(() async {
      await _db
          .into(_db.budgets)
          .insertOnConflictUpdate(
            BudgetsCompanion.insert(
              id: budget.id,
              categoryId: Value(budget.categoryId),
              createdAt: budget.createdAt.millisecondsSinceEpoch,
              updatedAt: _now().millisecondsSinceEpoch,
            ),
          );
      await (_db.delete(
        _db.budgetLimits,
      )..where((l) => l.budgetId.equals(budget.id))).go();
      for (final one in budget.limits) {
        await _db
            .into(_db.budgetLimits)
            .insert(
              BudgetLimitsCompanion.insert(
                budgetId: budget.id,
                month: one.month.iso,
                onlyThisMonth: one.onlyThisMonth ? 1 : 0,
                limitMinor: Value(one.limit?.paise),
              ),
            );
      }
    }),
  );

  @override
  Future<Result<void>> delete(String id) => guard(
    () => (_db.delete(_db.budgets)..where((b) => b.id.equals(id))).go(),
  );

  @override
  Future<Result<bool>> recordAlert(
    String budgetId,
    YearMonth month,
    int threshold,
  ) => guard(
    () => _db.transaction(() async {
      final given =
          await (_db.select(_db.budgetAlerts)..where(
                (a) => a.budgetId.equals(budgetId) & a.month.equals(month.iso),
              ))
              .map((row) => row.threshold)
              .get();
      if (given.contains(threshold)) return false;
      // After the warning for 100%, the one for 80% would be old news.
      for (final each in [80, 100]) {
        if (each > threshold || given.contains(each)) continue;
        await _db
            .into(_db.budgetAlerts)
            .insert(
              BudgetAlertsCompanion.insert(
                budgetId: budgetId,
                month: month.iso,
                threshold: each,
              ),
            );
      }
      return true;
    }),
  );
}
