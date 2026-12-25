import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/routing/routes.dart';

import '../../support/app.dart';
import '../../support/entries.dart';
import '../../support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  /// Until files are written and deleted.
  Future<void> work(TestApp app) async {
    for (var i = 0; i < 20; i++) {
      await app.wait();
      await app.tester.pump();
    }
    await app.settle();
  }

  Future<TestApp> open(WidgetTester tester, String page) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        await data.add(entry(note: 'Tea', on: '2026-07-01'));
      },
      page: page,
    );
    return app;
  }

  /// Gives the saved file back to the "Open" dialog.
  void giveBack(TestApp app, List<int> bytes) =>
      app.phone.files.next = File('${app.phone.folder.path}/chosen')
        ..writeAsBytesSync(bytes);

  Future<int> entries(TestApp app) => app.read(
    () async =>
        (await app.data.db.select(app.data.db.transactions).get()).length,
  );

  testWidgets('J1: save with a password, change something, restore', (
    tester,
  ) async {
    final app = await open(tester, Routes.backup);
    expect(find.textContaining('There is no backup yet'), findsOneWidget);
    await app.tapText('Save a backup');
    await app.type('Password', 'short');
    await app.tapText('Choose a place');
    expect(app.phone.files.saved, isNull);
    await app.type('Password', 'correct horse');
    await app.type('Repeat the password', 'correct horse');
    await app.tapText('Choose a place');
    await work(app);
    expect(app.phone.files.savedName, 'SpendWise-backup-2026-07-28.zip');
    expect(find.text('Backup saved'), findsOneWidget);
    await app.settle();
    expect(find.text('Last backup: 28 Jul 2026'), findsOneWidget);

    await app.read(() => app.data.add(entry(note: 'later')));
    expect(await entries(app), 2);
    giveBack(app, app.phone.files.saved!);
    await app.tapText('Restore a backup');
    await work(app);
    await app.type('Password', 'wrong horse');
    await app.tapText('Open');
    await work(app);
    expect(find.text('Wrong password. Try again.'), findsOneWidget);
    await app.type('Password', 'correct horse');
    await app.tapText('Open');
    await work(app);
    expect(find.text('Replace all data?'), findsOneWidget);
    expect(
      find.text('1 transaction, 1 Jul 2026 to 1 Jul 2026'),
      findsOneWidget,
    );
    expect(find.textContaining('2 transactions'), findsOneWidget);
    await app.tapText('Cancel');
    expect(await entries(app), 2);

    giveBack(app, app.phone.files.saved!);
    await app.tapText('Restore a backup');
    await work(app);
    await app.type('Password', 'correct horse');
    await app.tapText('Open');
    await work(app);
    await app.tapText('Replace');
    await work(app);
    expect(find.text('Backup restored'), findsOneWidget);
    expect(await entries(app), 1);
    expect(app.phone.files.next!.existsSync(), isFalse);
    await app.settle();
  });

  testWidgets('F2: what fell due before a restore is added once', (
    tester,
  ) async {
    final app = await open(tester, Routes.backup);
    await app.read(() => app.data.recurring.save(plan(), testToday));
    await app.tapText('Save a backup');
    await app.tapText('Protect with a password');
    await app.tapText('Choose a place');
    await work(app);
    app.time = DateTime(2026, 9, 2, 9);
    giveBack(app, app.phone.files.saved!);
    await app.tapText('Restore a backup');
    await work(app);
    await app.tapText('Replace');
    await work(app);
    // Tea, and the rent of August and September.
    expect(await entries(app), 3);
  });

  testWidgets('J1: giving up in the dialog is not a backup', (tester) async {
    final app = await open(tester, Routes.backup);
    app.phone.files.goesOn = false;
    await app.tapText('Save a backup');
    await app.tapText('Protect with a password');
    expect(find.textContaining('Everybody who finds'), findsOneWidget);
    await app.tapText('Choose a place');
    await work(app);
    expect(find.textContaining('There is no backup yet'), findsOneWidget);
  });

  testWidgets('J1: a wrong file is explained', (tester) async {
    final app = await open(tester, Routes.backup);
    giveBack(app, utf8.encode('hello'));
    await app.tapText('Restore a backup');
    await work(app);
    expect(find.text('This file is not a SpendWise backup.'), findsOneWidget);
  });

  testWidgets('J2, J3: export, and import with a preview', (tester) async {
    final app = await open(tester, Routes.backup);
    await app.tapText('Export transactions');
    await app.tapText('All transactions');
    await work(app);
    expect(app.phone.files.savedName, 'SpendWise-transactions-2026-07-28.csv');
    final table = utf8.decode(app.phone.files.saved!);
    expect(table, contains('2026-07-01,expense,250.00,INR,Wallet,,Snacks,Tea'));

    giveBack(
      app,
      utf8.encode(
        '${table}2026-07-02,expense,5,INR,Wallet,,Snacks,new\n'
        '2026-07-03,expense,7,INR,Purse,,Snacks,\n'
        '2026-07-04,expense,0,INR,Wallet,,Snacks,\n',
      ),
    );
    await app.tapText('Import transactions');
    await app.tapText('Choose file');
    await work(app);
    expect(find.text('3 transactions found'), findsOneWidget);
    expect(find.text('Add 1 transaction'), findsOneWidget);
    await app.expectText('Line 5');
    expect(find.textContaining('larger than 0'), findsOneWidget);
    expect(await entries(app), 1, reason: 'a preview changes nothing');
    await app.tapText('Also add 1 that needs something new');
    expect(find.text('New account: Purse'), findsOneWidget);
    await app.tapText('Add 2 transactions');
    await work(app);
    expect(await entries(app), 3);
    final balances = await app.read(app.data.balances);
    expect(balances['wallet'], 100000 - 25000 - 500);
    expect(balances.values, contains(-700));
  });

  testWidgets('J2, J3: a database that cannot be read is explained', (
    tester,
  ) async {
    final app = await open(tester, Routes.backup);
    await app.read(
      () => app.data.db.customStatement('DROP TABLE transaction_photos'),
    );
    await app.tapText('Export transactions');
    await app.tapText('All transactions');
    await work(app);
    expect(find.textContaining('could not be saved'), findsOneWidget);

    giveBack(app, utf8.encode('date'));
    await app.tapText('Import transactions');
    await app.tapText('Choose file');
    await work(app);
    // The page is ready again, and the copy of the file is gone.
    expect(find.text('Choose file'), findsOneWidget);
    expect(find.textContaining('could not be saved'), findsWidgets);
    expect(app.phone.files.next!.existsSync(), isFalse);
  });

  testWidgets('S5: erase asks, and offers a backup', (tester) async {
    final app = await open(tester, Routes.settings);
    await app.tapText('Erase all data');
    await app.tapText('Save a backup first');
    expect(app.title('Backup and export'), findsOneWidget);
    expect(await entries(app), 1);
    await app.back();
    await app.tapText('Erase all data');
    await app.tapText('Erase everything');
    await work(app);
    expect(await entries(app), 0);
    expect(find.text('Everything was erased'), findsOneWidget);
  });

  testWidgets('S6: About shows the version and the licences', (tester) async {
    final app = await open(tester, Routes.settings);
    await app.tapText('About SpendWise');
    final version = RegExp(
      r'^version: ([\d.]+)',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())![1]!;
    expect(find.text(version), findsOneWidget);
    expect(find.byType(AboutDialog), findsOneWidget);
  });
}
