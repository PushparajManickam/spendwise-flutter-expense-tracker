import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import 'steps.dart';

/// Budgets, recurring transactions, goals and reports together, on a phone.
/// It needs an app without data, because it checks exact figures.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a payment due today counts in the budget and in the report, '
      'once, also after a restart', (tester) async {
    await start(tester);
    await tap(tester, 'Plan');
    await tap(tester, 'Add budget');
    await tester.enterText(find.byType(TextField).first, '1000');
    await tap(tester, 'Save');
    await see(tester, find.text('₹1,000.00 left, 0% of ₹1,000.00'));

    await tap(tester, 'Recurring');
    await tap(tester, 'Add recurring transaction');
    await tester.enterText(find.byType(TextField).first, '850');
    await tap(tester, 'Category');
    await tap(tester, 'Rent');
    await tap(tester, 'Save');
    // It is due from today on, so today's entry is there at once.
    await tap(tester, 'Budgets');
    await see(tester, find.text('₹150.00 left, 85% of ₹1,000.00'));

    await tap(tester, 'Goals');
    await tap(tester, 'Add goal');
    await tester.enterText(find.byType(TextField).first, 'Phone');
    await tester.enterText(find.byType(TextField).at(1), '200');
    await tap(tester, 'Save');
    await tap(tester, 'Phone');
    await tap(tester, 'Add contribution');
    await tester.enterText(find.byType(TextField).first, '50');
    await tap(tester, 'Save');
    await see(tester, find.text('₹150.00 left, 25% of ₹200.00'));

    await stop(tester);
    await start(tester);
    // A contribution without an account changes no balance.
    await see(tester, find.text('−₹850.00'));
    await tap(tester, 'Reports');
    await see(tester, find.text('Spending so far'));
    await see(tester, find.text('−₹850.00'));
    await tap(tester, 'Plan');
    await see(tester, find.text('₹150.00 left, 85% of ₹1,000.00'));
    await stop(tester);
  });
}
