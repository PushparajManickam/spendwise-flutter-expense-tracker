import 'package:equatable/equatable.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/year_month.dart';

enum ReportPeriod { day, week, month, year, custom }

/// Which days belong to a period. The first day of a month and of a week
/// comes from the settings.
final class const ReportCalendar({
  required final int monthStartDay,
  required final int weekStartDay,
}) extends Equatable {
  YearMonth monthOf(CalendarDate date) =>
      YearMonth.containing(date, startDay: monthStartDay);

  /// The whole period around a day. A custom one has no shape of its own.
  DateRange around(CalendarDate date, ReportPeriod period) {
    switch (period) {
      case ReportPeriod.day || ReportPeriod.custom:
        return (from: date, until: date.addDays(1));
      case ReportPeriod.week:
        final from = date.addDays(-((date.weekday - weekStartDay) % 7));
        return (from: from, until: from.addDays(7));
      case ReportPeriod.month:
        return monthOf(date).range(startDay: monthStartDay);
      case ReportPeriod.year:
        final year = monthOf(date).year;
        return (
          from: CalendarDate(year, 1, monthStartDay),
          until: CalendarDate(year + 1, 1, monthStartDay),
        );
    }
  }

  /// The period that ends where [dates] begins. A custom one has as many days
  /// as [dates].
  DateRange before(DateRange dates, ReportPeriod period) =>
      period == ReportPeriod.custom
      ? (
          from: dates.from.addDays(-dates.from.daysUntil(dates.until)),
          until: dates.from,
        )
      : around(dates.from.addDays(-1), period);

  /// The period that begins where [dates] ends.
  DateRange after(DateRange dates, ReportPeriod period) =>
      period == ReportPeriod.custom
      ? (
          from: dates.until,
          until: dates.until.addDays(dates.from.daysUntil(dates.until)),
        )
      : around(dates.until, period);

  /// The size of the bars: small enough to show a course, and never so small
  /// that they do not fit on a phone.
  ReportPeriod partOf(DateRange dates, ReportPeriod period) => switch (period) {
    ReportPeriod.day || ReportPeriod.week => ReportPeriod.day,
    ReportPeriod.month => ReportPeriod.week,
    ReportPeriod.year => ReportPeriod.month,
    ReportPeriod.custom => switch (dates.from.daysUntil(dates.until)) {
      <= 14 => ReportPeriod.day,
      <= 100 => ReportPeriod.week,
      <= 750 => ReportPeriod.month,
      _ => ReportPeriod.year,
    },
  };

  /// Every day of [dates] is in exactly one part. The first and the last part
  /// can be shorter.
  List<DateRange> split(DateRange dates, ReportPeriod part) {
    final parts = <DateRange>[];
    var from = dates.from;
    while (from < dates.until) {
      final whole = around(from, part).until;
      final until = whole < dates.until ? whole : dates.until;
      parts.add((from: from, until: until));
      from = until;
    }
    return parts;
  }

  @override
  List<Object?> get props => [monthStartDay, weekStartDay];
}
