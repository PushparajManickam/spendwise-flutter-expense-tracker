import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/shared/models/money.dart';

import '../../support/app.dart';
import '../../support/entries.dart';
import '../../support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  Future<void> withGoal(TestData data, {String? account}) async {
    await data.fill();
    ok(
      await data.goals.save(
        SavingsGoal(
          id: 'trip',
          name: 'Trip',
          target: const Money(10000),
          accountId: account,
          createdAt: testNow(),
        ),
      ),
    );
  }

  testWidgets('H1 to H6: from an empty page to a completed goal', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(prepare: (data) => data.fill(), page: Routes.goals);
    expect(find.text('No goals yet'), findsOneWidget);
    await app.tapText('Add goal');
    await app.type('Name', 'Trip');
    await app.type('Target amount', '100');
    await app.tapText('Save');
    expect(find.text('₹100.00 left, 0% of ₹100.00'), findsOneWidget);

    await app.tapText('Trip');
    await app.tapText('Add contribution');
    await app.type('Amount', '100');
    await app.tapText('Save');
    expect(find.text('Completed, 100% of ₹100.00'), findsOneWidget);

    await app.tap(find.byTooltip('Delete contribution of 28 Jul 2026'));
    expect(find.text('₹100.00 left, 0% of ₹100.00'), findsOneWidget);
    await app.tapText('Undo');
    expect(find.text('Completed, 100% of ₹100.00'), findsOneWidget);
  });

  testWidgets('H2: a higher target opens a completed goal again', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await withGoal(data);
        ok(
          await data.goals.saveContribution(
            GoalContribution(
              id: 'c',
              goalId: 'trip',
              amount: const Money(10000),
              date: testToday,
              createdAt: testNow(),
            ),
          ),
        );
      },
      page: Routes.editGoal('trip'),
    );
    await app.type('Target amount', '250');
    await app.tapText('Save');
    await app.go(Routes.goal('trip'));
    expect(find.text('₹150.00 left, 40% of ₹250.00'), findsOneWidget);
  });

  testWidgets('H4: a contribution into an account is a transfer', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) => withGoal(data, account: 'bank'),
      page: Routes.goal('trip'),
    );
    await app.tapText('Add contribution');
    await app.type('Amount', '40');
    await app.tapText('From account');
    // The account of the goal itself is not offered.
    expect(find.text('Bank'), findsNothing);
    await app.tap(find.text('Wallet').last);
    await app.tapText('Save');
    expect(find.text('₹60.00 left, 40% of ₹100.00'), findsOneWidget);
    await app.tapText('Tue, 28 Jul 2026');
    expect(app.title('Edit entry'), findsOneWidget);
    expect((await app.read(app.data.balances))['bank'], 4000);
  });

  testWidgets('deleting says what is lost', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await withGoal(data);
        ok(
          await data.goals.saveContribution(
            GoalContribution(
              id: 'c',
              goalId: 'trip',
              amount: const Money(100),
              date: testToday,
              createdAt: testNow(),
            ),
          ),
        );
      },
      page: Routes.editGoal('trip'),
    );
    await app.tapText('Delete');
    expect(
      find.textContaining('contribution without an account is deleted too'),
      findsOneWidget,
    );
    await app.tap(find.widgetWithText(FilledButton, 'Delete'));
    expect(find.text('No goals yet'), findsOneWidget);
  });

  testWidgets('an archived goal takes no more money', (tester) async {
    final app = TestApp(tester);
    await app.start(prepare: withGoal, page: Routes.editGoal('trip'));
    await app.tapText('Archive');
    await app.go(Routes.goals);
    expect(find.text('Archived'), findsOneWidget);
    await app.tapText('Trip');
    expect(find.text('Add contribution'), findsNothing);
  });
}
