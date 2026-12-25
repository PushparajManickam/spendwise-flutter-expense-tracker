import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';

/// Asks for a first and a last day, up to [today]. Null means that nothing
/// was chosen.
Future<DateRange?> chooseDates(
  BuildContext context, {
  required DateRange? current,
  required CalendarDate today,
}) async {
  final last = today.asDateTime;
  final initial = current == null
      ? null
      : DateTimeRange(
          start: current.from.asDateTime,
          end: current.until.addDays(-1).asDateTime,
        );
  final chosen = await showDateRangePicker(
    context: context,
    currentDate: last,
    firstDate: CalendarDate.parse(Limits.firstDate).asDateTime,
    lastDate: initial != null && initial.end.isAfter(last) ? initial.end : last,
    initialDateRange: initial,
    initialEntryMode: DatePickerEntryMode.calendarOnly,
  );
  return chosen == null
      ? null
      : (
          from: CalendarDate.of(chosen.start),
          until: CalendarDate.of(chosen.end).addDays(1),
        );
}
