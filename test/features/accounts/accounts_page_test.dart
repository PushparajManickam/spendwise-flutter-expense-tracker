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

  testWidgets('C1: a new loan begins as "I owe" and is listed under debts', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(prepare: (data) => data.fill(), page: Routes.accounts);
    await app.tapText('Add account');
    await app.tapText('Loan');
    await app.type('Name', 'Car loan');
    await app.type('Opening balance', '5,000');
    await app.tapText('Save');
    expect(app.title('Accounts'), findsOneWidget);
    expect(find.text('Car loan'), findsOneWidget);
    expect(find.text('−₹5,000.00'), findsOneWidget);
    expect(find.text('Debts'), findsOneWidget);
  });

  testWidgets('W6: every problem stands beside its field, until it is solved', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(page: Routes.newAccount);
    await app.type('Opening balance', '12.345');
    await app.tapText('Save');
    expect(find.text('Type a name.'), findsOneWidget);
    expect(find.textContaining('Use digits only'), findsOneWidget);
    await app.type('Name', 'Bank');
    expect(find.text('Type a name.'), findsNothing);
    expect(find.textContaining('Use digits only'), findsOneWidget);
  });

  testWidgets('C2: a name that is taken is explained at the field', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(prepare: (data) => data.fill(), page: Routes.newAccount);
    await app.type('Name', 'wallet');
    await app.tapText('Save');
    expect(
      find.descendant(
        of: app.field('Name'),
        matching: find.text('This name is already used.'),
      ),
      findsOneWidget,
    );
    await app.type('Name', 'wallet 2');
    await app.tapText('Save');
    final names = await app.read(app.data.accounts.balances);
    expect(names.map((item) => item.account.name), contains('wallet 2'));
  });

  testWidgets('W6: leaving a changed form asks first', (tester) async {
    final app = TestApp(tester);
    await app.start(page: Routes.accounts);
    await app.tapText('Add account');
    await app.back();
    expect(app.title('Accounts'), findsOneWidget);

    await app.tapText('Add account');
    await app.type('Name', 'Bank');
    await app.back();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await app.tapText('Cancel');
    expect(find.text('Bank'), findsOneWidget);
    await app.back();
    await app.tapText('Leave');
    expect(app.title('Accounts'), findsOneWidget);
  });

  testWidgets('C5, C7: history, and a corrected balance', (tester) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        await data.add(entry());
        await data.add(entry(details: const Transfer('bank'), paise: 10000));
      },
      page: Routes.accounts,
    );
    await app.tapText('Wallet');
    expect(find.textContaining('Balance ₹750.00'), findsOneWidget);
    expect(find.textContaining('Balance ₹650.00'), findsOneWidget);

    await app.tapText('Correct balance');
    await app.type('Real balance', '600');
    await app.tapText('Save');
    expect(app.title('Wallet'), findsOneWidget);
    expect(find.text('Balance correction'), findsOneWidget);
    expect(find.text('−₹50.00'), findsOneWidget);
    expect(find.text('₹600.00'), findsOneWidget);
  });

  testWidgets('C6: a used account is archived and can come back', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        await data.add(entry());
      },
      page: Routes.accounts,
    );
    await app.tapText('Wallet');
    await app.tap(find.byTooltip('Edit'));
    expect(find.text('Delete'), findsNothing);
    await app.tapText('Archive');
    expect(find.text('Cash, archived'), findsOneWidget);
    expect(find.text('Correct balance'), findsNothing);
    await app.back();
    expect(find.text('Archived'), findsOneWidget);

    await app.tapText('Wallet');
    await app.tap(find.byTooltip('Edit'));
    await app.tapText('Bring back');
    await app.back();
    expect(find.text('Archived'), findsNothing);
  });

  testWidgets('C6: an unused account can be deleted, after a question', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(prepare: (data) => data.fill(), page: Routes.accounts);
    await app.tapText('Card');
    await app.tap(find.byTooltip('Edit'));
    await app.tapText('Delete');
    await app.tapText('Cancel');
    expect(app.title('Edit account'), findsOneWidget);
    await app.tapText('Delete');
    await app.tap(find.widgetWithText(FilledButton, 'Delete'));
    expect(app.title('Accounts'), findsOneWidget);
    expect(find.text('Card'), findsNothing);
  });

  testWidgets('W8: without an account, the page says what to do', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) => data.db.delete(data.db.accounts).go(),
      page: Routes.accounts,
    );
    await app.tapText('Add account');
    expect(app.title('New account'), findsOneWidget);
  });

  testWidgets('an account that does not exist is explained', (tester) async {
    final app = TestApp(tester);
    await app.start();
    for (final page in [
      Routes.account('x'),
      Routes.editAccount('x'),
      Routes.correctBalance('x'),
    ]) {
      await app.go(page);
      expect(find.text('This does not exist any more'), findsOneWidget);
      await app.tapText('Go back');
      expect(app.title('Home'), findsOneWidget);
    }
  });

  testWidgets('W8: a problem while reading offers to try again', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start();
    await app.read(
      () => app.data.db.customStatement('ALTER TABLE accounts RENAME TO away'),
    );
    await app.go(Routes.accounts);
    expect(tester.takeException(), isNotNull);
    expect(find.text('This could not be read'), findsOneWidget);
    await app.read(
      () => app.data.db.customStatement('ALTER TABLE away RENAME TO accounts'),
    );
    await app.tapText('Try again');
    expect(find.text('Cash'), findsWidgets);
  });
}
