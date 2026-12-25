import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

/// A reminder on the day before a due date.
typedef DueReminder = ({DateTime at, UpcomingPayment payment});

/// The nearest reminders after [now]. A phone keeps only a limited number, and
/// each start of the app plans them again.
List<DueReminder> dueReminders(
  List<RecurringItem> items, {
  required DateTime now,

  /// Minutes after midnight.
  required int minute,
  int limit = 50,
}) {
  final reminders = <DueReminder>[
    for (final item in items)
      if (item.recurring case final plan
          when plan.remind && plan.frequency != Frequency.daily)
        for (final date
            in plan.upcoming
                .skipWhile((date) => !_at(date, minute).isAfter(now))
                .take(limit))
          (at: _at(date, minute), payment: (dueOn: date, item: item)),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return reminders.take(limit).toList();
}

/// The wall clock of the phone, so it stays nine o'clock when the clock
/// changes in spring.
DateTime _at(CalendarDate dueOn, int minute) =>
    DateTime(dueOn.year, dueOn.month, dueOn.day - 1, minute ~/ 60, minute % 60);
