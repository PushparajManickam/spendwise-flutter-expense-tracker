import 'package:equatable/equatable.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';

/// A budget or report month. With start day 25, January 2026 runs from
/// 25 January to 24 February.
final class YearMonth extends Equatable {
  new(int year, int month) : _first = CalendarDate(year, month, 1);

  /// The month a day belongs to.
  factory containing(CalendarDate date, {required int startDay}) =>
      date.day >= startDay
      ? YearMonth(date.year, date.month)
      : YearMonth(date.year, date.month - 1);

  final CalendarDate _first;

  int get year => _first.year;
  int get month => _first.month;

  bool operator <(YearMonth other) => _first < other._first;

  YearMonth addMonths(int months) => YearMonth(year, month + months);

  DateRange range({required int startDay}) => (
    from: CalendarDate(year, month, startDay),
    until: CalendarDate(year, month + 1, startDay),
  );

  @override
  List<Object?> get props => [_first];

  @override
  String toString() => _first.iso.substring(0, 7);
}
