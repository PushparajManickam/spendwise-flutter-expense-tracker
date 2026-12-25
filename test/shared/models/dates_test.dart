import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/year_month.dart';

void main() {
  group('W5: a day is a day', () {
    test('and not a moment', () {
      final justAfterMidnight = DateTime(2026, 12, 24, 0, 0, 1);
      final justBeforeMidnight = DateTime(2026, 12, 24, 23, 59, 59);
      final day = CalendarDate(2026, 12, 24);
      expect(CalendarDate.of(justAfterMidnight), day);
      expect(CalendarDate.of(justBeforeMidnight), day);
    });

    test('and is stored as a text that sorts correctly', () {
      final day = CalendarDate(2026, 3, 5);
      expect(day.iso, '2026-03-05');
      expect(CalendarDate.parse('2026-03-05'), day);
    });

    test('and adding days never loses or repeats one', () {
      // Runs over leap years and every change to and from summer time.
      var day = CalendarDate(2000, 1, 1);
      final seen = <String>{};
      while (day < CalendarDate(2032, 1, 1)) {
        expect(seen.add(day.iso), isTrue, reason: '$day came twice');
        final next = day.addDays(1);
        expect(day < next, isTrue, reason: '$day');
        expect(next.addDays(-1), day);
        day = next;
      }
      expect(seen.length, 11688); // 32 years, 8 of them leap years
      expect(seen, containsAll(['2000-02-29', '2028-02-29']));
      expect(seen, isNot(contains('2026-02-29')));
    });

    test('and compares by date', () {
      final days = [
        CalendarDate(2026, 12, 24),
        CalendarDate(2025, 12, 31),
        CalendarDate(2026, 2, 28),
      ]..sort();
      expect(days.map((d) => d.iso), [
        '2025-12-31',
        '2026-02-28',
        '2026-12-24',
      ]);
      expect(days.first <= days.first, isTrue);
      expect(days.first < days.first, isFalse);
    });
  });

  group('W3: a month', () {
    YearMonth monthOf(int day, {required int startDay}) =>
        .containing(CalendarDate(2026, 12, day), startDay: startDay);

    test('starts on the chosen day and has the name of its first day', () {
      expect(monthOf(24, startDay: 1), YearMonth(2026, 12));
      expect(monthOf(24, startDay: 25), YearMonth(2026, 11));
      expect(monthOf(25, startDay: 25), YearMonth(2026, 12));
    });

    test('stops before the first day of the next one', () {
      expect(YearMonth(2026, 11).range(startDay: 25), (
        from: CalendarDate(2026, 11, 25),
        until: CalendarDate(2026, 12, 25),
      ));
      expect(YearMonth(2026, 12).range(startDay: 1), (
        from: CalendarDate(2026, 12, 1),
        until: CalendarDate(2027, 1, 1),
      ));
    });

    test('before January is December of the year before', () {
      expect(YearMonth(2026, 1).addMonths(-1), YearMonth(2025, 12));
      expect(YearMonth(2026, 12).addMonths(1), YearMonth(2027, 1));
      expect(
        YearMonth.containing(CalendarDate(2026, 1, 9), startDay: 10),
        YearMonth(2025, 12),
      );
    });

    test('holds every day exactly once, for each possible start day', () {
      for (var startDay = 1; startDay <= 28; startDay++) {
        var month = YearMonth(2023, 12);
        var range = month.range(startDay: startDay);
        for (
          var day = range.from;
          day < CalendarDate(2029, 1, 1);
          day = day.addDays(1)
        ) {
          if (range.until <= day) {
            month = month.addMonths(1);
            range = month.range(startDay: startDay);
            expect(day, range.from, reason: 'gap before $day');
          }
          expect(
            YearMonth.containing(day, startDay: startDay),
            month,
            reason: '$day with start day $startDay',
          );
        }
      }
    });
  });
}
