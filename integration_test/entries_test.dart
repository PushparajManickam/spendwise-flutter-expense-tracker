import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/bootstrap.dart';
import 'package:spendwise/core/database/open_database.dart';
import 'package:spendwise/core/services/phone_photo_store.dart';

/// The most important path, on a phone, with the real file and the background
/// isolate. It needs an app without data, because it checks exact figures.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> start(WidgetTester tester) async {
    late Widget app;
    await startApp(
      openDatabase,
      PhonePhotoStore.open,
      show: (widget) => app = widget,
    );
    await tester.pumpWidget(KeyedSubtree(key: UniqueKey(), child: app));
    await tester.pumpAndSettle();
  }

  /// Waits for the database, which answers from another isolate.
  Future<void> see(WidgetTester tester, Finder target) async {
    for (var i = 0; i < 50 && target.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final shown = [
      for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
    ];
    expect(target, findsWidgets, reason: 'The page shows $shown');
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await see(tester, find.text(text));
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> add(
    WidgetTester tester, {
    required String type,
    required String amount,
    required String field,
    required String choice,
  }) async {
    await tester.tap(find.byTooltip('Add entry'));
    await see(tester, find.text(type));
    await tap(tester, type);
    await tester.enterText(find.byType(TextField).first, amount);
    await tap(tester, field);
    await tap(tester, choice);
    await tap(tester, 'Save');
  }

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

    await tester.pumpWidget(const SizedBox());
    await GetIt.instance.reset();
    await start(tester);
    await see(tester, find.text('₹949.50'));
    await tester.pumpWidget(const SizedBox());
    await GetIt.instance.reset();
  });
}
