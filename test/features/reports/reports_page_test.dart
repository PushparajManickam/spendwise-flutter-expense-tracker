import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';

import '../../support/app.dart';
import '../../support/entries.dart';
import '../../support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  Future<void> twoMonths(TestData data) async {
    await data.fill();
    await data.add(entry(on: '2026-06-10', paise: 20000));
    await data.add(entry(on: '2026-07-10', paise: 13000));
    await data.add(entry(paise: 500, details: const Refund('books')));
  }

  testWidgets('G1: a running month is compared honestly', (tester) async {
    final app = TestApp(tester);
    await app.start(prepare: twoMonths);
    await app.tapText('Reports');
    expect(find.text('July 2026'), findsOneWidget);
    expect(find.text('Spending so far'), findsOneWidget);
    expect(
      find.text('So far 38% less than the whole of June 2026'),
      findsOneWidget,
    );
    // Not a percentage of nothing.
    expect(find.text('No income in June 2026'), findsOneWidget);

    await app.tap(find.byTooltip('Previous period'));
    expect(find.text('June 2026'), findsOneWidget);
    expect(find.text('Spending so far'), findsNothing);
    expect(find.text('No spending in May 2026'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byIcon(Icons.chevron_left),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await app.tap(find.byTooltip('Next period'));
    expect(find.text('July 2026'), findsOneWidget);
  });

  testWidgets('G1: every size, and back to today', (tester) async {
    final app = TestApp(tester);
    await app.start(prepare: twoMonths, page: Routes.reports);
    for (final (size, name) in [
      ('Day', 'Tue, 28 Jul 2026'),
      ('Week', '27 Jul to 2 Aug 2026'),
      ('Year', '2026'),
      ('Month', 'July 2026'),
    ]) {
      await app.tapText(size);
      expect(find.text(name), findsOneWidget);
    }
    // From an older month to its first week.
    await app.tap(find.byTooltip('Previous period'));
    await app.tapText('Week');
    expect(find.text('1 Jun to 7 Jun 2026'), findsOneWidget);
  });

  testWidgets('G3: a category below zero is listed without a share', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(prepare: twoMonths, page: Routes.reports);
    await app.expectText('Books');
    expect(find.text('−₹5.00'), findsOneWidget);
    await app.expectText('100%');
    expect(find.text('0%'), findsNothing);
    await app.tapText('Snacks');
    expect(app.title('Transactions'), findsOneWidget);
    expect(find.text('−₹130.00'), findsWidgets);
    expect(find.text('−₹200.00'), findsNothing);
  });

  testWidgets('G4, G5, G7: accounts, savings and the lists', (tester) async {
    final app = TestApp(tester);
    await app.start(prepare: twoMonths, page: Routes.reports);
    // The page has two charts with such a button.
    await app.tap(find.text('Show as list').first);
    await app.expectText('6 Jul to 12 Jul 2026');
    await app.reveal(find.text('Income: ₹0.00\nSpending: ₹125.00'));
    await app.reveal(find.text('Savings by month'));
    await app.tapText('Show as list');
    await app.expectText('June 2026');
    expect(find.text('−₹200.00'), findsOneWidget);
    // The first list, far above, is still open.
    expect(
      find.text('6 Jul to 12 Jul 2026', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('G6: own dates', (tester) async {
    final app = TestApp(tester);
    await app.start(prepare: twoMonths, page: Routes.reports);
    await app.tapText('Own dates');
    await tester.tap(find.text('10').hitTestable().last);
    await app.settle();
    await tester.tap(find.text('12').hitTestable().last);
    await app.settle();
    await tester.tap(find.text('Save'));
    await app.settle();
    expect(find.text('10 Jul to 12 Jul 2026'), findsOneWidget);
    expect(find.text('−₹130.00'), findsOneWidget);
    expect(find.text('Change dates'), findsOneWidget);
  });
}
