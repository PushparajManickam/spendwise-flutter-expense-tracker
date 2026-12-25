import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'steps.dart';

/// The most important path, on a phone, with the real file and the background
/// isolate. It needs an app without data, because it checks exact figures.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('income, expense, transfer, edit, delete and undo survive a '
      'restart', (tester) async {
    await start(tester);
    await see(tester, find.text('₹0.00'));
    // A second account for the transfer.
    await tap(tester, 'Accounts');
    await tap(tester, 'Add account');
    await tester.enterText(find.byType(TextField).first, 'Bank');
    await tap(tester, 'Save');
    await tap(tester, 'Home');

    await add(
      tester,
      type: 'Income',
      amount: '1000',
      field: 'Category',
      choice: 'Salary',
    );
    await see(tester, find.text('₹1,000.00'));
    await add(
      tester,
      type: 'Expense',
      amount: '250.50',
      field: 'Category',
      choice: 'Food',
    );
    await see(tester, find.text('₹749.50'));
    await add(
      tester,
      type: 'Transfer',
      amount: '300',
      field: 'To account',
      choice: 'Bank',
    );
    await tap(tester, 'Accounts');
    await see(tester, find.text('₹449.50'));
    await see(tester, find.text('₹300.00'));

    // Edit: 250.50 becomes 50.50.
    await tap(tester, 'Transactions');
    await tap(tester, 'Food');
    await tester.enterText(find.byType(TextField).first, '50.50');
    await tap(tester, 'Save');
    await see(tester, find.text('−₹50.50'));

    // Delete, and bring it back.
    await tap(tester, 'Food');
    await tester.tap(find.byTooltip('Delete'));
    await see(tester, find.text('Undo'));
    expect(find.text('−₹50.50'), findsNothing);
    await tap(tester, 'Undo');
    await see(tester, find.text('−₹50.50'));

    await stop(tester);
    await start(tester);
    await see(tester, find.text('₹949.50'));
    await stop(tester);
  });
}
