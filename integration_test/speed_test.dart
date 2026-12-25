import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/bootstrap.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/open_database.dart';
import 'package:spendwise/core/services/open_phone.dart';
import 'package:spendwise/features/accounts/presentation/accounts_page.dart';
import 'package:spendwise/features/reports/presentation/reports_page.dart';
import 'package:spendwise/features/transactions/presentation/transactions_page.dart';

import 'steps.dart';

/// How long somebody waits after some years of use: 10,000 entries in three
/// years. It has its own file and leaves the data of the app alone.
///
/// The numbers count only with `--profile`. The limit is wide, because it
/// must hold on a slow phone too.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const limit = Duration(seconds: 2);

  Finder amountOn<T extends Widget>() =>
      find.descendant(of: find.byType(T), matching: find.textContaining('₹'));

  testWidgets('10,000 entries: every page opens quickly', (tester) async {
    final folder = Directory.systemTemp.createTempSync('spendwise');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/speed.sqlite');
    final prepared = AppDatabase(openFile(file));
    await prepared.customStatement('''
WITH RECURSIVE n(i) AS (SELECT 0 UNION ALL SELECT i + 1 FROM n WHERE i < 9999)
INSERT INTO transactions (id, type, amount_minor, occurred_on, account_id,
       category_id, note, created_at, updated_at)
SELECT 'speed' || i, 'expense', 100 + i,
       date('now', 'localtime', '-' || (i / 9) || ' days'),
       (SELECT id FROM accounts LIMIT 1), c.id, 'Entry ' || i, 9999 - i, i
  FROM n JOIN (SELECT id, row_number() OVER (ORDER BY id) - 1 AS place
                 FROM categories WHERE kind = 'expense') c
           ON c.place = i % 8''');
    await prepared.close();

    late Widget app;
    final times = <String, int>{};
    Future<void> measure(
      String name,
      Future<void> Function() action,
      Finder target,
    ) async {
      final watch = Stopwatch()..start();
      await action();
      while (target.evaluate().isEmpty) {
        await tester.pump(const Duration(milliseconds: 4));
        expect(watch.elapsed, lessThan(limit), reason: name);
      }
      times[name] = watch.elapsedMilliseconds;
      await tester.pumpAndSettle();
    }

    await measure('start', () async {
      await startApp(
        () async => AppDatabase(openFile(file)),
        openPhone,
        show: (widget) => app = widget,
      );
      await tester.pumpWidget(app);
    }, find.textContaining('₹'));
    await measure(
      'list',
      () => tester.tap(find.text('Transactions').last),
      amountOn<TransactionsPage>(),
    );
    // It waits 300 ms by itself, until the typing stops.
    await measure('search', () async {
      // `enterText` does nothing in a profile build.
      final field = tester.widget<TextField>(find.byType(TextField).first);
      field.controller!.text = 'Entry 9876';
      field.onChanged!('Entry 9876');
    }, find.textContaining('₹99.76'));
    await measure(
      'reports',
      () => tester.tap(find.text('Reports').last),
      amountOn<ReportsPage>(),
    );
    await measure(
      'accounts',
      () => tester.tap(find.text('Accounts').last),
      amountOn<AccountsPage>(),
    );
    debugPrint('SPEED $times');
    await stop(tester);
  });
}
