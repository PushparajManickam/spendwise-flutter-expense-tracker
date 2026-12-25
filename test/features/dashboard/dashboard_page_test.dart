import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';

import '../../support/app.dart';
import '../../support/entries.dart';
import '../../support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  Future<TestApp> open(WidgetTester tester, List<Transaction> entries) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        for (final entry in entries) {
          await data.add(entry);
        }
      },
    );
    return app;
  }

  testWidgets('a new user sees zeros and no empty charts', (tester) async {
    final app = TestApp(tester);
    await app.start();
    expect(find.text('July 2026'), findsOneWidget);
    expect(find.byType(BarChart), findsNothing);
    expect(find.text('No spending in this month.'), findsWidgets);
    for (final tip in ['Previous month', 'Next month']) {
      final button = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip(tip),
          matching: find.byType(IconButton),
        ),
      );
      expect(button.onPressed, isNull);
    }
  });

  testWidgets('A1 to A4: the figures, and they change with a new entry', (
    tester,
  ) async {
    final app = await open(tester, [
      entry(details: const Income('pay'), paise: 100000),
      entry(paise: 30000),
    ]);
    expect(find.text('₹1,650.00'), findsOneWidget);
    expect(find.text('−₹300.00'), findsWidgets);
    expect(find.text('₹700.00'), findsOneWidget);

    await app.tap(find.byTooltip('Add entry'));
    await app.type('Amount', '900');
    await app.tapText('Category');
    await app.tapText('Books');
    await app.tapText('Save');
    expect(find.text('₹750.00'), findsOneWidget);
    expect(find.text('₹200.00 more spent than earned'), findsOneWidget);
  });

  testWidgets('A5: five categories, the others together, and a tap', (
    tester,
  ) async {
    final app = await open(tester, [
      for (final (index, id) in ['snacks', 'books', 'snacks'].indexed)
        entry(details: Expense(id), paise: 10000 * (index + 1)),
    ]);
    await app.expectText('67%');
    await app.expectText('33%');
    await app.tap(find.text('67%'));
    expect(app.title('Transactions'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'Snacks'), findsOneWidget);
    expect(
      find.widgetWithText(InputChip, '1 Jul to 31 Jul 2026'),
      findsOneWidget,
    );
    expect(find.text('Books'), findsNothing);
  });

  testWidgets('A5: with seven categories, two are together', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        final all = await data.categories.all();
        final expenses = all.where(
          (category) => category.kind.name == 'expense' && !category.isBuiltIn,
        );
        for (final (index, category) in expenses.take(7).indexed) {
          await data.add(
            entry(details: Expense(category.id), paise: 1000 * (index + 1) + 1),
          );
        }
      },
    );
    await app.expectText('All others');
    // 3 of 28 for both: the third category, and the two smallest together.
    expect(find.text('₹30.02'), findsOneWidget);
    expect(find.text('11%'), findsNWidgets(2));
    await app.tapText('All others');
    expect(app.title('Transactions'), findsOneWidget);
  });

  testWidgets('A6: the list has the same numbers as the chart', (tester) async {
    final app = await open(tester, [
      entry(paise: 100, on: '2026-07-03'),
      entry(paise: 250, on: '2026-07-03'),
      entry(paise: 777, on: '2026-07-28'),
    ]);
    final chart = tester.widget<BarChart>(find.byType(BarChart));
    final bars = [
      for (final group in chart.data.barGroups) group.barRods.single.toY,
    ];
    expect(bars, hasLength(31));
    expect((bars[2], bars[27], bars[0]), (350, 777, 0));
    expect(find.text('Highest: Tue, 28 Jul 2026'), findsOneWidget);
    await app.tapText('Show as list');
    expect(find.text('Fri, 3 Jul 2026'), findsOneWidget);
    expect(find.text('₹3.50'), findsOneWidget);
    await app.tapText('Hide list');
    expect(find.text('₹3.50'), findsNothing);
  });

  testWidgets('A6: a day with more refunds than expenses', (tester) async {
    await open(tester, [
      entry(details: const Refund('snacks'), paise: 500),
      entry(paise: 100, on: '2026-07-01'),
    ]);
    final chart = tester.widget<BarChart>(find.byType(BarChart));
    expect((chart.data.minY, chart.data.maxY), (-500, 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('A8: from month to month, back to the oldest entry', (
    tester,
  ) async {
    final app = await open(tester, [
      entry(paise: 100, on: '2026-05-10'),
      entry(paise: 200, on: '2026-07-10'),
    ]);
    await app.tap(find.byTooltip('Previous month'));
    expect(find.text('June 2026'), findsOneWidget);
    await app.expectText('No entries in this month.');
    await app.tap(find.byTooltip('Previous month'));
    expect(find.text('May 2026'), findsOneWidget);
    expect(find.text('−₹1.00'), findsWidgets);
    // Always today's balance.
    await app.expectText('₹947.00');
    await app.tap(find.byTooltip('Previous month'));
    expect(find.text('May 2026'), findsOneWidget);
    await app.tap(find.byTooltip('Next month'));
    await app.tap(find.byTooltip('Next month'));
    expect(find.text('July 2026'), findsOneWidget);
  });

  testWidgets('W3: another start day shows the dates', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) => data.db.customStatement(
        'UPDATE app_settings SET month_start_day = 25',
      ),
    );
    expect(find.text('July 2026'), findsOneWidget);
    expect(find.text('25 Jul to 24 Aug 2026'), findsOneWidget);
  });

  testWidgets('A1: archived accounts with a balance are named', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        final card = (await data.accounts.balances())
            .firstWhere((item) => item.account.id == 'card')
            .account;
        ok(await data.accounts.save(card.withArchivedAt(testNow())));
      },
    );
    expect(find.text('Includes 1 archived account'), findsOneWidget);
  });

  testWidgets('after a night in the background, all is read again', (
    tester,
  ) async {
    final app = await open(tester, []);
    // Another connection could not tell the app about its change either.
    await app.read(
      () => app.data.db.customInsert(
        "UPDATE accounts SET opening_balance_minor = 100 WHERE id = 'bank'",
      ),
    );
    await app.settle();
    expect(find.text('₹951.00'), findsNothing);
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await app.settle();
    expect(find.text('₹951.00'), findsOneWidget);
  });
}
