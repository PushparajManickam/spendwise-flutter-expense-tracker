import 'package:spendwise/shared/models/calendar_date.dart';

/// Includes the day `from` and stops before the day `until`. Where two periods
/// meet, no entry is counted twice and none is missed.
typedef DateRange = ({CalendarDate from, CalendarDate until});
