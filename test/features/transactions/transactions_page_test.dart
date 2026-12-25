import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/services/photo_store.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/money.dart';

import '../../support/app.dart';
import '../../support/entries.dart';
import '../../support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  Future<TestApp> open(
    WidgetTester tester, {
    List<Transaction> entries = const [],
    String page = Routes.transactions,
  }) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        for (final entry in entries) {
          await data.add(entry);
        }
      },
      page: page,
    );
    return app;
  }

  Future<List<Transaction>> stored(TestApp app) async => [
    for (final item in await app.read(
      () => app.data.transactions.list(const TransactionFilter(), limit: 100),
    ))
      (await app.read(() => app.data.transactions.find(item.transaction.id)))!,
  ];

  group('form', () {
    testWidgets('A7, B1: an amount and a category are enough', (tester) async {
      final app = await open(tester);
      await app.tap(find.byTooltip('Add entry'));
      await app.type('Amount', '1,250.50');
      await app.tapText('Category');
      await app.tapText('Snacks');
      await app.tapText('Save');
      expect(app.title('Transactions'), findsOneWidget);
      expect(find.text('−₹1,250.50'), findsOneWidget);
      expect(find.text('Tue, 28 Jul 2026'), findsOneWidget);
    });

    testWidgets('A7: the first entry of all takes the oldest account', (
      tester,
    ) async {
      final app = TestApp(tester);
      await app.start(
        prepare: (data) async {
          ok(
            await data.accounts.save(
              Account(
                id: 'a',
                name: 'A bank',
                type: AccountType.bank,
                openingBalance: Money.zero,
                createdAt: DateTime.now().add(const Duration(days: 1)),
              ),
            ),
          );
        },
        page: Routes.newTransaction(),
      );
      expect(find.text('Cash'), findsOneWidget);
    });

    testWidgets('B9: an empty form names every problem', (tester) async {
      final app = await open(tester, page: Routes.newTransaction());
      await app.tapText('Save');
      expect(find.text('Type an amount.'), findsOneWidget);
      expect(find.text('Choose a category.'), findsOneWidget);
      await app.tapText('Transfer');
      expect(find.text('Choose an account.'), findsOneWidget);
      expect(find.text('Choose a category.'), findsNothing);
    });

    testWidgets('B8: a wrong tap on the type loses nothing', (tester) async {
      final app = await open(tester, page: Routes.newTransaction());
      await app.tapText('Category');
      await app.tapText('Snacks');
      await app.tapText('Income');
      expect(find.text('Snacks'), findsNothing);
      await app.tapText('Expense');
      expect(find.text('Snacks'), findsOneWidget);
    });

    testWidgets('B8: a transfer does not offer the same account twice', (
      tester,
    ) async {
      final app = await open(
        tester,
        page: Routes.newTransaction(account: 'wallet'),
      );
      await app.tapText('Transfer');
      await app.type('Amount', '20');
      await app.tapText('To account');
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Wallet'),
        ),
        findsNothing,
      );
      await app.tapText('Bank');
      await app.tapText('Save');
      expect(find.textContaining('Wallet to Bank'), findsOneWidget);
      expect(find.text('₹20.00'), findsOneWidget);
    });

    testWidgets('B1: "Save and add another" keeps the account, not the text', (
      tester,
    ) async {
      final app = await open(
        tester,
        page: Routes.newTransaction(account: 'bank'),
      );
      for (final amount in ['10', '20']) {
        await app.type('Amount', amount);
        await app.tapText('Category');
        await app.tapText('Snacks');
        await app.tapText('Save and add another');
        expect(find.text(amount), findsNothing);
        expect(find.text('Bank'), findsOneWidget);
      }
      final entries = await stored(app);
      expect({for (final e in entries) e.amount.paise}, {1000, 2000});
      expect({for (final e in entries) e.accountId}, {'bank'});
      // Nothing is typed now, so leaving needs no question.
      await app.back();
      expect(find.text('Leave without saving?'), findsNothing);
    });

    testWidgets('W6: two fast taps on Save save once', (tester) async {
      final app = await open(tester, page: Routes.newTransaction());
      await app.type('Amount', '10');
      await app.tapText('Category');
      await app.tapText('Snacks');
      await tester.tap(find.text('Save'));
      await tester.tap(find.text('Save'));
      await app.settle();
      expect(await stored(app), hasLength(1));
    });

    testWidgets('W6: if saving fails, the text is still there', (tester) async {
      final app = await open(tester, page: Routes.newTransaction());
      await app.type('Amount', '10');
      await app.tapText('Category');
      await app.tapText('Snacks');
      await app.read(
        () => app.data.db.customStatement('PRAGMA query_only = ON'),
      );
      await app.tapText('Save');
      expect(find.textContaining('could not be saved'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      await app.read(
        () => app.data.db.customStatement('PRAGMA query_only = OFF'),
      );
      await app.tapText('Save');
      expect(await stored(app), hasLength(1));
    });

    testWidgets('B2: every field of an entry can change', (tester) async {
      final app = await open(
        tester,
        entries: [entry(note: 'tea', id: 'x')],
      );
      await app.tapText('Snacks');
      expect(app.title('Edit entry'), findsOneWidget);
      await app.tapText('Income');
      await app.type('Amount', '5');
      await app.tapText('Category');
      await app.tapText('Pay');
      await app.type('Note', 'bonus');
      await app.tapText('Mon, 20 Jul 2026');
      await app.tapText('3');
      await app.tapText('OK');
      await app.tapText('Save');
      final changed = (await stored(app)).single;
      expect(changed.id, 'x');
      expect(changed.details, const Income('pay'));
      expect((changed.amount.paise, changed.note), (500, 'bonus'));
      expect(changed.date.iso, '2026-07-03');
    });

    testWidgets('an entry with archived names can still be edited', (
      tester,
    ) async {
      final app = await open(tester, entries: [entry(id: 'x')]);
      await app.read(() async {
        final wallet = (await app.data.accounts.balances())
            .firstWhere((item) => item.account.id == 'wallet')
            .account;
        ok(await app.data.accounts.save(wallet.withArchivedAt(testNow())));
      });
      await app.go(Routes.transaction('x'));
      expect(find.text('Wallet'), findsOneWidget);
      await app.type('Amount', '7');
      await app.tapText('Save');
      expect((await stored(app)).single.accountId, 'wallet');
      await app.go(Routes.newTransaction());
      expect(find.text('Wallet'), findsNothing);
      await app.tapText('Account');
      expect(find.text('Wallet'), findsNothing);
    });

    testWidgets('a category can be added from the list of categories', (
      tester,
    ) async {
      final app = await open(tester, page: Routes.newTransaction());
      await app.type('Amount', '10');
      await app.tapText('Category');
      await app.tapText('Manage categories');
      await app.tapText('Add expense category');
      await app.type('Name', 'Chai');
      await app.tapText('Save');
      await app.back();
      expect(find.text('10'), findsOneWidget);
      await app.tapText('Category');
      await app.tapText('Chai');
      await app.tapText('Save');
      expect(await stored(app), hasLength(1));
    });
  });

  group('photos', () {
    testWidgets('B7: up to five are added, and one is removed', (tester) async {
      final app = await open(tester, entries: [entry(id: 'x')]);
      await app.tapText('Snacks');
      for (var i = 1; i <= 5; i++) {
        app.photos.next = Ok('$i.jpg');
        await app.tapText(i.isEven ? 'Take photo' : 'Choose photo');
      }
      expect(app.photos.asked, contains(PhotoSource.camera));
      expect(find.text('Photos (5 of 5)'), findsOneWidget);
      expect(find.text('Take photo'), findsNothing);
      await app.tap(find.bySemanticsLabel(RegExp('Open photo 2')));
      await app.tap(find.byTooltip('Remove photo'));
      await app.tapText('Save');
      expect((await stored(app)).single.photos, [
        '1.jpg',
        '3.jpg',
        '4.jpg',
        '5.jpg',
      ]);
      expect(find.textContaining('4 photos'), findsOneWidget);
    });

    testWidgets('B7: no photo, or no camera', (tester) async {
      final app = await open(tester, page: Routes.newTransaction());
      app.photos.next = const Ok(null);
      await app.tapText('Take photo');
      expect(find.text('Photos (0 of 5)'), findsOneWidget);
      app.photos.next = const Err(PhotoFailed());
      await app.tapText('Take photo');
      expect(find.textContaining('could not be added'), findsOneWidget);
    });

    testWidgets('a missing file shows a placeholder', (tester) async {
      final app = await open(
        tester,
        entries: [
          entry(photos: ['gone.jpg']),
        ],
      );
      await app.tapText('Snacks');
      await app.settle();
      expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    });

    testWidgets('at the start, files without an entry are cleaned up', (
      tester,
    ) async {
      final app = await open(
        tester,
        entries: [
          entry(photos: ['a.jpg']),
        ],
      );
      expect(app.photos.usedAtStart, {'a.jpg'});
    });
  });

  group('delete', () {
    testWidgets('B3: undo brings back the photos and the place', (
      tester,
    ) async {
      final app = await open(
        tester,
        entries: [
          entry(id: 'a', note: 'one', at: 1),
          entry(id: 'b', note: 'two', at: 2, photos: ['p.jpg']),
          entry(id: 'c', note: 'three', at: 3),
        ],
      );
      final before = await stored(app);
      await app.tap(find.textContaining('two'));
      await app.tap(find.byTooltip('Delete'));
      expect(app.title('Transactions'), findsOneWidget);
      expect(find.textContaining('two'), findsNothing);
      // W7: at least five seconds.
      await tester.pump(const Duration(seconds: 5));
      await tester.tap(find.text('Undo'));
      await app.settle();
      expect(await stored(app), before);
      expect(find.textContaining('two'), findsOneWidget);
    });

    testWidgets('B3: the offer ends', (tester) async {
      final app = await open(tester, entries: [entry()]);
      await app.tapText('Snacks');
      await app.tap(find.byTooltip('Delete'));
      await tester.pump(const Duration(seconds: 10));
      await app.settle();
      expect(find.text('Undo'), findsNothing);
      expect(find.text('No entries yet'), findsOneWidget);
    });
  });

  group('list', () {
    final entries = [
      entry(id: 'tea', note: 'masala tea', on: '2026-07-01'),
      entry(id: 'move', details: const Transfer('bank'), on: '2026-07-02'),
      entry(id: 'pay', details: const Income('pay'), account: 'bank'),
    ];

    testWidgets('B4: search waits, keeps the cursor, and can be cleared', (
      tester,
    ) async {
      final app = await open(tester, entries: entries);
      await tester.enterText(app.field('Search'), 'xyz');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('masala'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      await app.settle();
      expect(find.text('Nothing found'), findsOneWidget);
      // The same field is still in use, so the user can go on typing.
      expect(tester.testTextInput.isVisible, isTrue);
      await app.tapText('Clear filters');
      expect(find.textContaining('masala'), findsOneWidget);
      await app.type('Search', 'TEA');
      expect(find.text('Snacks'), findsOneWidget);
      expect(find.text('Pay'), findsNothing);
    });

    testWidgets('B5: filters are visible, work together and can be removed', (
      tester,
    ) async {
      final app = await open(tester, entries: entries);
      await app.tapText('Account');
      await app.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Bank'),
        ),
      );
      expect(find.widgetWithText(InputChip, 'Bank'), findsOneWidget);
      expect(find.text('Pay'), findsOneWidget);
      expect(find.text('Transfer'), findsOneWidget);
      expect(find.text('Snacks'), findsNothing);

      await app.tapText('Category');
      await app.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Pay'),
        ),
      );
      expect(find.text('Transfer'), findsNothing);
      await app.tap(find.byTooltip('Remove filter: Account'));
      await app.tap(find.byTooltip('Remove filter: Category'));
      expect(find.text('Snacks'), findsOneWidget);
    });

    testWidgets('B5: dates in the address are a filter', (tester) async {
      final app = await open(
        tester,
        entries: entries,
        page: Routes.filteredTransactions(
          from: '2026-07-01',
          until: '2026-07-03',
        ),
      );
      expect(find.text('1 Jul to 2 Jul 2026'), findsOneWidget);
      expect(find.text('Snacks'), findsOneWidget);
      expect(find.text('Pay'), findsNothing);
      await app.go('/transactions?from=2026-02-30&until=x');
      expect(find.text('Dates'), findsOneWidget);
      expect(find.text('Pay'), findsOneWidget);
    });

    testWidgets('B5: a range of dates is chosen in the calendar', (
      tester,
    ) async {
      final app = await open(tester, entries: entries);
      await app.tapText('Dates');
      await tester.tap(find.text('1').last);
      await tester.pump();
      await tester.tap(find.text('2').last);
      await tester.pump();
      await app.tapText('Save');
      expect(find.text('1 Jul to 2 Jul 2026'), findsOneWidget);
      expect(find.text('Pay'), findsNothing);
    });

    testWidgets('scrolling to the end loads the older entries', (tester) async {
      final app = await open(
        tester,
        entries: [
          for (var i = 0; i < 120; i++) entry(note: 'number $i', at: i),
        ],
      );
      for (var i = 0; i < 12; i++) {
        await tester.fling(
          find.byType(ListView).last,
          const Offset(0, -3000),
          5000,
        );
        await app.settle();
      }
      expect(find.textContaining('number 0'), findsOneWidget);
    });

    testWidgets('a tap on the open tab removes the filters', (tester) async {
      final app = await open(
        tester,
        entries: entries,
        page: Routes.filteredTransactions(category: 'pay'),
      );
      expect(find.text('Snacks'), findsNothing);
      await app.tapText('Transactions');
      expect(find.text('Snacks'), findsOneWidget);
    });
  });
}
