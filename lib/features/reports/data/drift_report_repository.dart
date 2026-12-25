import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/features/reports/domain/report.dart';
import 'package:spendwise/features/reports/domain/report_calendar.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/money.dart';

final class const DriftReportRepository(
  final AppDatabase _db,
  final CategoryRepository _categories,
  final Clock _now,
) implements ReportRepository {
  @override
  Stream<Report> watch(ReportRequest request) => _db.watchTogether({
    _db.transactions,
    _db.accounts,
    _db.categories,
    _db.appSettings,
  }, () => _read(request));

  Future<Report> _read(ReportRequest request) async {
    final settings = await _db.select(_db.appSettings).getSingle();
    final calendar = ReportCalendar(
      monthStartDay: settings.monthStartDay,
      weekStartDay: settings.weekStartDay,
    );
    final today = CalendarDate.of(_now());
    final oldest = await _db.firstEntryDate().getSingle();
    var firstDay = oldest == null ? today : CalendarDate.parse(oldest);
    // An entry of a wrong clock can lie in the future.
    if (today < firstDay) firstDay = today;

    final period = request.period;
    final dates = switch (request.dates) {
      null => calendar.around(today, period),
      final chosen when period == ReportPeriod.custom => chosen,
      final chosen => calendar.around(chosen.from, period),
    };
    final part = calendar.partOf(dates, period);
    final totals = await _db
        .totalsByCategory(dates.from.iso, dates.until.iso)
        .get();
    final categories = {
      for (final category in await _categories.all()) category.id: category,
    };
    List<CategoryTotal> ofKind(String kind) => [
      for (final row in totals)
        if (row.kind == kind)
          (
            category: categories[row.categoryId]!,
            amount: Money(row.totalMinor!),
          ),
    ]..sort((a, b) => b.amount.compareTo(a.amount));

    final thisMonth = calendar.monthOf(today);
    final months = [
      for (var back = 11; back >= 0; back--)
        if (thisMonth.addMonths(-back) case final month
            when calendar.monthOf(firstDay) <= month)
          month.range(startDay: calendar.monthStartDay),
    ];

    return Report(
      period: period,
      calendar: calendar,
      today: today,
      firstDay: firstDay,
      sums: (await _sums(dates, [dates])).single,
      before: await _before(calendar.before(dates, period)),
      part: part,
      parts: await _sums(dates, calendar.split(dates, part)),
      spendingByCategory: ofKind('expense'),
      incomeByCategory: ofKind('income'),
      accounts: await _db
          .totalsByAccount(dates.from.iso, dates.until.iso)
          .map(
            (row) => (
              id: row.id,
              name: row.name,
              income: Money(row.incomeMinor!),
              spending: Money(row.spendingMinor!),
            ),
          )
          .get(),
      lastMonths: oldest == null
          ? const []
          : await _sums((
              from: months.first.from,
              until: months.last.until,
            ), months),
    );
  }

  Future<PeriodSums> _before(DateRange dates) async =>
      (await _sums(dates, [dates])).single;

  Future<List<PeriodSums>> _sums(DateRange all, List<DateRange> parts) async =>
      groupDays(
        await _db
            .totalsByDay(all.from.iso, all.until.iso)
            .map(
              (row) => (
                date: CalendarDate.parse(row.occurredOn),
                income: Money(row.incomeMinor!),
                spending: Money(row.spendingMinor!),
              ),
            )
            .get(),
        parts,
      );
}
