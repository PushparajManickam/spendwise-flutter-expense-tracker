import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';

import '../../support/app.dart';
import '../../support/entries.dart';
import '../../support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  Future<int> count(TestApp app) async => (await app.read(
    () => app.data.transactions.list(const TransactionFilter(), limit: 1000),
  )).length;

  testWidgets('F1, F3: a new plan with a reminder', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) => data.fill(),
      page: Routes.recurringPlans,
    );
    expect(app.notifications.asked, 0);
    await app.tapText('Add recurring transaction');
    await app.type('Amount', '250');
    await app.tapText('Category');
    await app.tapText('Snacks');
    await app.type('Note', 'Tiffin');
    // Every month from today, 28 July.
    await app.expectText(
      'Saving creates 1 entry at once, because it is already due.',
    );
    await app.tapText('Remind me');
    expect(app.notifications.asked, 1);
    await app.tapText('Save');

    expect(app.title('Plan'), findsOneWidget);
    // The next one is due in 31 days.
    expect(find.text('Nothing is due.'), findsOneWidget);
    expect(find.text('Tiffin'), findsOneWidget);
    expect(await count(app), 1);
    final first = app.notifications.planned.first;
    expect(first.at, DateTime(2026, 8, 27, 9));
    expect(first.notice.title, 'Tiffin');
    expect(first.notice.text, 'Due tomorrow, 28 Aug 2026');
  });

  testWidgets('without permission the app says so and saves the plan', (
    tester,
  ) async {
    final app = TestApp(tester)..notifications.isAllowed = false;
    await app.start(
      prepare: (data) async {
        await data.fill();
        ok(await data.recurring.save(plan(), testToday));
      },
      page: Routes.recurring('rent'),
    );
    await app.tapText('Remind me');
    expect(find.textContaining('does not allow notifications'), findsOneWidget);
    await app.tapText('Save');
    final saved = await app.read(() => app.data.recurring.find('rent'));
    expect(saved!.remind, isTrue);
  });

  testWidgets('S4: another time plans the reminders again', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        ok(await data.recurring.save(plan(remind: true), testToday));
      },
      page: Routes.settings,
    );
    expect(app.notifications.planned.first.at, DateTime(2026, 7, 31, 9));
    await app.tapText('Time of reminders');
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '7');
    await tester.enterText(find.byType(TextField).last, '15');
    await tester.tap(find.text('OK'));
    await app.settle();
    expect(find.text('7:15 AM'), findsOneWidget);
    expect(app.notifications.planned.first.at, DateTime(2026, 7, 31, 7, 15));
  });

  testWidgets('F1: due entries appear when the app comes back', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        ok(
          await data.recurring.save(
            plan(frequency: Frequency.daily, start: '2026-07-29'),
            testToday,
          ),
        );
      },
    );
    expect(await count(app), 0);
    app.time = DateTime(2026, 7, 31, 8);
    await app.leaveAndReturn();
    expect(await count(app), 3);
  });

  testWidgets('more than 100 are created only after a yes', (tester) async {
    final app = TestApp(tester)..time = DateTime(2027, 7, 28);
    await app.start(
      prepare: (data) async {
        await data.fill();
        ok(
          await data.recurring.save(
            plan(frequency: Frequency.daily),
            testToday,
          ),
        );
      },
    );
    expect(find.text('Create 362 entries?'), findsOneWidget);
    await app.tapText('Cancel');
    expect(await count(app), 0);
    // Asked again at the next start, and not each time the app comes back.
    await app.leaveAndReturn();
    expect(find.text('Create 362 entries?'), findsNothing);
  });

  testWidgets('a tap on a reminder opens what is due', (tester) async {
    final app = TestApp(tester);
    await app.start();
    app.notifications.tap();
    await app.settle();
    expect(app.title('Plan'), findsOneWidget);
    expect(find.text('Nothing repeats yet'), findsOneWidget);
  });

  testWidgets('deleting asks first and keeps the entries', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        ok(await data.recurring.save(plan(start: '2026-07-01'), testToday));
      },
      page: Routes.recurringPlans,
    );
    await app.tap(find.text('Rent').last);
    await app.tap(find.byTooltip('Delete'));
    expect(find.textContaining('No more entries'), findsOneWidget);
    await app.tap(find.widgetWithText(FilledButton, 'Delete'));
    expect(find.text('Nothing repeats yet'), findsOneWidget);
    expect(await count(app), 1);
  });

  testWidgets('an account that a plan needs cannot be archived', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        ok(await data.recurring.save(plan(), testToday));
      },
      page: Routes.editAccount('wallet'),
    );
    expect(find.textContaining('recurring transaction "Rent"'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    await app.tapText('Archive');
    expect(app.title('Edit account'), findsOneWidget);

    await app.go(Routes.editCategory('snacks'));
    expect(find.textContaining('recurring transaction "Rent"'), findsOneWidget);
  });

  testWidgets('a last date can be removed again', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        ok(await data.recurring.save(plan(end: '2026-12-01'), testToday));
      },
      page: Routes.recurring('rent'),
    );
    await app.tap(find.byTooltip('Remove: Last date (optional)'));
    await app.tapText('Save');
    final saved = await app.read(() => app.data.recurring.find('rent'));
    expect(saved!.end, isNull);
  });
}
