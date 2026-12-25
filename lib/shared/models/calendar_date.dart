import 'dart:math';

import 'package:equatable/equatable.dart';

/// A day without a time or a time zone. It is built on UTC, so adding days
/// never meets a clock change.
final class CalendarDate extends Equatable implements Comparable<CalendarDate> {
  /// A day or month that is too large moves on: day 32 of January is
  /// 1 February.
  new(int year, int month, int day) : _utc = DateTime.utc(year, month, day);

  /// The day that a clock on the wall shows at this moment.
  new of(DateTime moment) : this(moment.year, moment.month, moment.day);

  /// Reads the form in which the database stores a day, "2026-12-24".
  new parse(String iso) : _utc = DateTime.parse('${iso}T00:00:00Z');

  /// Null when [iso] is not a real day.
  static CalendarDate? tryParse(String iso) {
    if (DateTime.tryParse('${iso}T00:00:00Z') == null) return null;
    final date = CalendarDate.parse(iso);
    return date.iso == iso ? date : null;
  }

  final DateTime _utc;

  int get year => _utc.year;
  int get month => _utc.month;
  int get day => _utc.day;

  /// 1 is Monday and 7 is Sunday.
  int get weekday => _utc.weekday;

  /// Midnight on the clock of the phone, for a calendar on the screen.
  DateTime get asDateTime => DateTime(year, month, day);

  String get iso => _utc.toIso8601String().substring(0, 10);

  CalendarDate addDays(int days) => CalendarDate(year, month, day + days);

  /// The same day in another month, or the last day of a shorter one: one month
  /// after 31 January is 28 or 29 February.
  CalendarDate addMonths(int months) {
    final lastDay = CalendarDate(year, month + months + 1, 0).day;
    return CalendarDate(year, month + months, min(day, lastDay));
  }

  /// How many days later [other] is.
  int daysUntil(CalendarDate other) => other._utc.difference(_utc).inDays;

  bool operator <(CalendarDate other) => _utc.isBefore(other._utc);
  bool operator <=(CalendarDate other) => !_utc.isAfter(other._utc);

  @override
  int compareTo(CalendarDate other) => _utc.compareTo(other._utc);

  @override
  List<Object?> get props => [_utc];

  @override
  String toString() => iso;
}
