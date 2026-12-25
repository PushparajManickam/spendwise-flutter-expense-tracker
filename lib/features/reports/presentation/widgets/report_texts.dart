import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/features/reports/domain/report_calendar.dart';
import 'package:spendwise/l10n/app_localizations.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/percent.dart';

/// "July 2026" for a whole month, and the first and the last day for a part
/// of one.
String periodName(
  DateRange dates,
  ReportPeriod period,
  ReportCalendar calendar,
  AppLocalizations texts,
) {
  final isWhole = calendar.around(dates.from, period) == dates;
  return switch (period) {
    ReportPeriod.day when isWhole => formatDay(dates.from),
    ReportPeriod.month when isWhole => formatMonth(
      calendar.monthOf(dates.from),
    ),
    ReportPeriod.year when isWhole => '${calendar.monthOf(dates.from).year}',
    _ => formatRange(dates, texts),
  };
}

/// The same for the line below a chart.
String shortPeriodName(
  DateRange dates,
  ReportPeriod period,
  ReportCalendar calendar,
) => switch (period) {
  ReportPeriod.month => formatShortMonth(calendar.monthOf(dates.from)),
  ReportPeriod.year => '${calendar.monthOf(dates.from).year}',
  _ => formatShortDate(dates.from),
};

/// How an amount compares with the period before. Null when there was nothing
/// then, because a percentage of nothing does not exist.
String? changeText(
  Money now,
  Money before, {
  required String name,
  required bool isRunning,
  required AppLocalizations texts,
}) {
  final difference = now - before;
  final percent = percentOf(
    difference.isNegative ? -difference.paise : difference.paise,
    before.paise,
  );
  if (percent == null) return null;
  if (percent == 0) return texts.aboutSame(name);
  // A period that is not over is compared with a whole one. That has to be
  // said, or the 2nd of a month would look like great savings.
  if (difference.isNegative) {
    return isRunning
        ? texts.lessSoFar(percent, name)
        : texts.less(percent, name);
  }
  return isRunning ? texts.moreSoFar(percent, name) : texts.more(percent, name);
}
