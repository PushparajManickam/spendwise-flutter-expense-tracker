import 'package:equatable/equatable.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';

enum Frequency { daily, weekly, monthly, yearly }

/// All due dates, without an end. Each one is counted from [start] and not from
/// the one before. So the 31st comes back after a shorter month.
Iterable<CalendarDate> occurrences(
  CalendarDate start,
  Frequency frequency,
) sync* {
  for (var k = 0; ; k++) {
    yield switch (frequency) {
      Frequency.daily => start.addDays(k),
      Frequency.weekly => start.addDays(7 * k),
      Frequency.monthly => start.addMonths(k),
      Frequency.yearly => start.addMonths(12 * k),
    };
  }
}

/// A plan that creates an entry on each due date.
final class const RecurringTransaction({
  required final String id,
  required final TransactionDetails details,
  required final Money amount,
  required final String accountId,
  required final Frequency frequency,
  required final CalendarDate start,
  required final DateTime createdAt,

  /// The last day on which an entry may be due.
  final CalendarDate? end,

  /// The first date without an entry. Null when the plan has ended.
  final CalendarDate? nextDue,
  final String note = '',
  final bool remind = false,
}) extends Equatable {
  /// The due dates that have no entry yet.
  Iterable<CalendarDate> get upcoming {
    final next = nextDue;
    if (next == null) return const [];
    return occurrences(start, frequency)
        .skipWhile((date) => date < next)
        .takeWhile((date) => end == null || date <= end!);
  }

  /// The due dates until [day], with that day.
  Iterable<CalendarDate> dueUntil(CalendarDate day) =>
      upcoming.takeWhile((date) => date <= day);

  @override
  List<Object?> get props => [
    id,
    details,
    amount,
    accountId,
    frequency,
    start,
    createdAt,
    end,
    nextDue,
    note,
    remind,
  ];
}

/// A recurring transaction with the names a list shows.
typedef RecurringItem = ({
  RecurringTransaction recurring,
  String accountName,
  String? toAccountName,
  CategoryLook? category,
});

typedef UpcomingPayment = ({CalendarDate dueOn, RecurringItem item});

/// What is due in the next [days] days, soonest first. Today counts too.
List<UpcomingPayment> comingUp(
  List<RecurringItem> items, {
  required CalendarDate today,
  int days = 30,
}) => [
  for (final item in items)
    for (final date in item.recurring.dueUntil(today.addDays(days)))
      if (today <= date) (dueOn: date, item: item),
]..sort((a, b) => a.dueOn.compareTo(b.dueOn));
