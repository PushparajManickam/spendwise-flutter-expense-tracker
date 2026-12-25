import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/year_month.dart';

import '../../support/app.dart';
import '../../support/entries.dart';
import '../../support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  /// ₹500.00 for snacks since January.
  Future<void> withBudget(TestData data) async {
    await data.fill();
    ok(
      await data.budgets.save(
        Budget(
          id: 'b',
          categoryId: 'snacks',
          createdAt: testNow(),
          limits: [
            BudgetLimit(
              month: YearMonth(2026, 1),
              onlyThisMonth: false,
              limit: const Money(50000),
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('E1, E2: the first budget, then one for a category', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        await data.add(entry(paise: 24200));
      },
      page: Routes.plan,
    );
    expect(find.text('No budgets this month'), findsOneWidget);
    await app.tapText('Add budget');
    await app.type('Limit per month', '1000');
    await app.tapText('Save');
    expect(app.notifications.asked, 1);
    await app.expectText('₹758.00 left, 24% of ₹1,000.00');

    await app.tapText('Add budget');
    // There is one for everything now, so this one needs a category.
    await app.type('Limit per month', '100');
    await app.tapText('Save');
    expect(find.text('Choose a category.'), findsOneWidget);
    await app.tapText('Category');
    await app.tapText('Snacks');
    await app.tapText('Save');
    await app.expectText('Over by ₹142.00, 242% of ₹100.00');
    expect(find.bySemanticsLabel(RegExp('Used up')), findsWidgets);
  });

  testWidgets('a second budget for the same thing is explained', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(prepare: withBudget, page: Routes.newBudget);
    await app.tapText('One category');
    await app.type('Limit per month', '100');
    await app.tapText('Category');
    await app.tapText('Snacks');
    await app.tapText('Save');
    expect(find.textContaining('already a budget'), findsOneWidget);
  });

  testWidgets('E3, E7: a limit for one month, seen in the history', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(prepare: withBudget, page: Routes.budget('b'));
    expect(app.title('Budget: Snacks'), findsOneWidget);
    await app.tap(find.byTooltip('Edit'));
    await app.type('Limit per month', '700');
    await app.tap(find.text('July 2026').last);
    await app.tapText('September 2026');
    await app.tapText('Only September 2026');
    await app.tapText('Save');
    expect(app.title('Budget: Snacks'), findsOneWidget);
    await app.expectText('Only September 2026');
    expect(find.text('₹700.00'), findsOneWidget);
    await app.expectText('December 2025');
    expect(find.text('Without a budget'), findsWidgets);
    await app.tapText('December 2025');
    expect(app.title('Transactions'), findsOneWidget);
  });

  testWidgets('E6: a purchase warns in the app and as a notification', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(prepare: withBudget, page: Routes.newTransaction());
    await app.type('Amount', '450');
    await app.tapText('Category');
    await app.tapText('Snacks');
    await app.tapText('Save');
    const warning = 'Snacks: at least 80% of the budget is used.';
    expect(find.text(warning), findsOneWidget);
    expect(app.notifications.shown.single.text, warning);
    await app.expectText('₹50.00 left, 90% of ₹500.00');
  });

  testWidgets('removing asks first and keeps the past', (tester) async {
    final app = TestApp(tester);
    await app.start(prepare: withBudget, page: Routes.editBudget('b'));
    await app.tap(find.byTooltip('Remove'));
    expect(find.textContaining('Earlier months keep theirs'), findsOneWidget);
    await app.tap(find.widgetWithText(FilledButton, 'Remove'));
    expect(find.text('No budgets this month'), findsOneWidget);
    final budget = await app.read(() => app.data.budgets.find('b'));
    expect(budget!.limitIn(YearMonth(2026, 6)), const Money(50000));
  });
}
