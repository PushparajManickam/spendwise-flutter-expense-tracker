import 'package:equatable/equatable.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/reports/domain/report_calendar.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/money.dart';

/// What the user wants to see. Without dates it is the period of today, and
/// it moves on by itself.
typedef ReportRequest = ({ReportPeriod period, DateRange? dates});

/// Income and spending of some days. A refund lowers the spending.
final class const PeriodSums({
  required final DateRange dates,
  required final Money income,
  required final Money spending,
}) extends Equatable {
  Money get savings => income - spending;

  @override
  List<Object?> get props => [dates, income, spending];
}

typedef DaySums = ({CalendarDate date, Money income, Money spending});

/// Puts the sums of single days together into the given periods.
List<PeriodSums> groupDays(Iterable<DaySums> days, List<DateRange> periods) => [
  for (final dates in periods)
    if (days.where((day) => dates.from <= day.date && day.date < dates.until)
        case final inside)
      PeriodSums(
        dates: dates,
        income: inside.fold(Money.zero, (sum, day) => sum + day.income),
        spending: inside.fold(Money.zero, (sum, day) => sum + day.spending),
      ),
];

typedef AccountSums = ({String id, String name, Money income, Money spending});

/// Everything in a report, read at one moment.
final class const Report({
  required final ReportPeriod period,
  required final ReportCalendar calendar,
  required final CalendarDate today,

  /// The day of the oldest entry, or today.
  required final CalendarDate firstDay,
  required final PeriodSums sums,
  required final PeriodSums before,

  /// The size of [parts].
  required final ReportPeriod part,
  required final List<PeriodSums> parts,

  /// Largest first.
  required final List<CategoryTotal> spendingByCategory,
  required final List<CategoryTotal> incomeByCategory,
  required final List<AccountSums> accounts,

  /// The last 12 months up to today, whichever period is shown. Months before
  /// the first entry are left out.
  required final List<PeriodSums> lastMonths,
}) extends Equatable {
  DateRange get dates => sums.dates;

  /// The period is not over, so its sums can still grow.
  bool get isRunning => dates.from <= today && today < dates.until;

  bool get hasEarlier => firstDay < dates.from;
  bool get hasLater => dates.until <= today;

  @override
  List<Object?> get props => [
    period,
    calendar,
    today,
    firstDay,
    sums,
    before,
    part,
    parts,
    spendingByCategory,
    incomeByCategory,
    accounts,
    lastMonths,
  ];
}

abstract interface class ReportRepository {
  /// Again after every change.
  Stream<Report> watch(ReportRequest request);
}
