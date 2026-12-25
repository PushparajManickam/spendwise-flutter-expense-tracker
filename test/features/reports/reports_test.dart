import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/features/reports/domain/report.dart';
import 'package:spendwise/features/reports/domain/report_calendar.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/money.dart';

import '../../support/entries.dart';

void main() {
  CalendarDate day(String iso) => CalendarDate.parse(iso);
  DateRange range(String from, String until) =>
      (from: day(from), until: day(until));

  group('G1: the days of a period', () {
    const normal = ReportCalendar(monthStartDay: 1, weekStartDay: 1);
    const special = ReportCalendar(monthStartDay: 25, weekStartDay: 7);

    for (final (calendar, period, expected) in [
      (normal, ReportPeriod.day, range('2026-07-28', '2026-07-29')),
      (normal, ReportPeriod.week, range('2026-07-27', '2026-08-03')),
      (normal, ReportPeriod.month, range('2026-07-01', '2026-08-01')),
      (normal, ReportPeriod.year, range('2026-01-01', '2027-01-01')),
      (special, ReportPeriod.week, range('2026-07-26', '2026-08-02')),
      (special, ReportPeriod.month, range('2026-07-25', '2026-08-25')),
      (special, ReportPeriod.year, range('2026-01-25', '2027-01-25')),
    ]) {
      test('${period.name}, month from ${calendar.monthStartDay}', () {
        expect(calendar.around(testToday, period), expected);
      });
    }

    test('January before the start day belongs to the year before', () {
      expect(
        special.around(day('2027-01-24'), ReportPeriod.year),
        range('2026-01-25', '2027-01-25'),
      );
    });

    test('own dates are compared with as many days before', () {
      expect(
        normal.before(range('2026-07-11', '2026-07-21'), ReportPeriod.custom),
        range('2026-07-01', '2026-07-11'),
      );
    });

    test('February is compared with the whole January', () {
      final february = normal.around(day('2026-02-10'), ReportPeriod.month);
      expect(
        normal.before(february, ReportPeriod.month),
        range('2026-01-01', '2026-02-01'),
      );
      expect(
        normal.after(february, ReportPeriod.month),
        range('2026-03-01', '2026-04-01'),
      );
    });
  });

  test('G2: the parts of any period have every day exactly once', () {
    final random = Random(5);
    for (var round = 0; round < 500; round++) {
      final calendar = ReportCalendar(
        monthStartDay: random.nextInt(28) + 1,
        weekStartDay: random.nextInt(7) + 1,
      );
      final from = day('2020-01-01').addDays(random.nextInt(3000));
      final dates = (from: from, until: from.addDays(random.nextInt(1500) + 1));
      final part = calendar.partOf(dates, ReportPeriod.custom);
      final parts = calendar.split(dates, part);
      final reason = '$dates $calendar';
      expect(parts.first.from, dates.from, reason: reason);
      expect(parts.last.until, dates.until, reason: reason);
      for (var i = 1; i < parts.length; i++) {
        expect(parts[i].from, parts[i - 1].until, reason: reason);
      }
      expect(parts.length, lessThanOrEqualTo(27), reason: reason);

      // So the parts together are always the whole.
      final days = [
        for (var i = 0; i < 40; i++)
          (
            date: from.addDays(random.nextInt(1600) - 50),
            income: Money(random.nextInt(100000)),
            spending: Money(random.nextInt(100000) - 50000),
          ),
      ];
      final whole = groupDays(days, [dates]).single;
      final grouped = groupDays(days, parts);
      expect(
        grouped.fold(Money.zero, (sum, one) => sum + one.savings),
        whole.savings,
        reason: reason,
      );
    }
  });

  group('with a database', () {
    late TestData data;
    setUp(() async {
      data = TestData();
      addTearDown(data.db.close);
      await data.fill();
    });

    Future<Report> report(ReportPeriod period, [DateRange? dates]) =>
        data.reports.watch((period: period, dates: dates)).first;

    test('G1 to G4: one month', () async {
      await data.add(entry(on: '2026-06-30', paise: 7000));
      await data.add(entry(on: '2026-07-01', paise: 5000));
      await data.add(entry(paise: 1000));
      await data.add(
        entry(paise: 300, on: '2026-07-28', details: const Refund('books')),
      );
      await data.add(entry(paise: 90000, details: const Income('pay')));
      // Moving money is neither income nor spending.
      await data.add(entry(paise: 4444, details: const Transfer('bank')));

      final july = await report(ReportPeriod.month);
      expect(july.dates, range('2026-07-01', '2026-08-01'));
      expect(july.sums.income, const Money(90000));
      expect(july.sums.spending, const Money(5700));
      expect(july.before.spending, const Money(7000));
      expect(july.isRunning, isTrue);
      expect(july.hasEarlier, isTrue);
      expect(july.hasLater, isFalse);
      expect(
        [for (final part in july.parts) part.spending.paise],
        // 1 to 5, 6 to 12, 13 to 19, 20 to 26, 27 to 31 July.
        [5000, 0, 0, 1000, -300],
      );
      expect(
        [
          for (final one in july.spendingByCategory)
            (one.category.name, one.amount.paise),
        ],
        [('Snacks', 6000), ('Books', -300)],
      );
      expect(july.accounts, [
        (
          id: 'wallet',
          name: 'Wallet',
          income: const Money(90000),
          spending: const Money(5700),
        ),
      ]);
    });

    test('a past period is not running, and later ones exist', () async {
      await data.add(entry(on: '2026-05-10'));
      final may = await report(
        ReportPeriod.month,
        range('2026-05-01', '2026-06-01'),
      );
      expect(may.isRunning, isFalse);
      expect(may.hasEarlier, isFalse);
      expect(may.hasLater, isTrue);
    });

    test('G5: savings of 12 months, whichever period is shown', () async {
      await data.add(entry(on: '2025-07-31', paise: 1)); // 13 months ago
      await data.add(
        entry(on: '2025-08-01', paise: 500, details: const Income('pay')),
      );
      await data.add(entry(on: '2026-07-02', paise: 200));
      for (final period in [ReportPeriod.day, ReportPeriod.year]) {
        final months = (await report(period)).lastMonths;
        expect(months, hasLength(12));
        expect(months.first.dates.from, day('2025-08-01'));
        expect(months.first.savings, const Money(500));
        expect(months.last.savings, const Money(-200));
      }
    });

    test('G5: months before the first entry are no zeros', () async {
      expect((await report(ReportPeriod.month)).lastMonths, isEmpty);
      await data.add(entry(on: '2026-06-10'));
      expect((await report(ReportPeriod.month)).lastMonths, hasLength(2));
    });

    test('G6: the first and the last day count', () async {
      for (final on in [
        '2026-07-09',
        '2026-07-10',
        '2026-07-12',
        '2026-07-13',
      ]) {
        await data.add(entry(id: on, on: on, paise: 100));
      }
      final own = await report(
        ReportPeriod.custom,
        range('2026-07-10', '2026-07-13'),
      );
      expect(own.sums.spending, const Money(200));
      expect(own.before.spending, const Money(100));
      expect(own.parts, hasLength(3));
    });

    test('the dashboard and the report agree', () async {
      final random = Random(9);
      for (var i = 0; i < 60; i++) {
        await data.add(
          entry(
            id: '$i',
            paise: random.nextInt(9999) + 1,
            on: testToday.addDays(-random.nextInt(60)).iso,
            details: const [
              Expense('snacks'),
              Refund('snacks'),
              Expense('books'),
              Income('pay'),
              Transfer('bank'),
            ][random.nextInt(5)],
          ),
        );
      }
      final month = await report(ReportPeriod.month);
      final board = await data.dashboard.watch().first;
      expect(month.sums.income, board.income);
      expect(month.sums.spending, board.spending);
      expect(month.spendingByCategory, board.categories);
      expect(month.lastMonths.last.savings, board.savings);
      expect(
        month.parts.fold(Money.zero, (sum, one) => sum + one.spending),
        board.spending,
      );
      expect(
        month.accounts.fold(Money.zero, (sum, one) => sum + one.spending),
        board.spending,
      );
    });
  });
}
