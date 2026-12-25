import 'package:intl/intl.dart';
import 'package:spendwise/l10n/app_localizations.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/year_month.dart';

/// 24 Dec 2026
String formatDate(CalendarDate date) =>
    DateFormat('d MMM yyyy').format(date.asDateTime);

/// Thu, 24 Dec 2026
String formatDay(CalendarDate date) =>
    DateFormat('EEE, d MMM yyyy').format(date.asDateTime);

/// 24 Dec
String formatShortDate(CalendarDate date) =>
    DateFormat('d MMM').format(date.asDateTime);

/// December 2026
String formatMonth(YearMonth month) =>
    DateFormat('MMMM yyyy').format(DateTime(month.year, month.month));

/// Dec
String formatShortMonth(YearMonth month) =>
    DateFormat('MMM').format(DateTime(month.year, month.month));

/// 25 Jan to 24 Feb 2027. Both days belong to the range.
String formatRange(DateRange range, AppLocalizations texts) {
  final last = range.until.addDays(-1);
  if (last == range.from) return formatDate(last);
  final first = range.from.year == last.year
      ? formatShortDate(range.from)
      : formatDate(range.from);
  return texts.fromTo(first, formatDate(last));
}

/// Monday. The first day is 1.
String formatWeekday(int weekday) =>
    DateFormat('EEEE').format(DateTime(2024, 1, weekday)); // A Monday.
