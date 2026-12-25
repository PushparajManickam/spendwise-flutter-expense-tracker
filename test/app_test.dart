import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/bootstrap.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/routing/app_router.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';
import 'package:spendwise/features/security/presentation/app_lock_cubit.dart';
import 'package:spendwise/features/settings/presentation/settings_cubit.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/injection.dart';
import 'package:spendwise/l10n/app_localizations.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/year_month.dart';

import 'support/app.dart';
import 'support/database.dart';
import 'support/entries.dart';
import 'support/fonts.dart';
import 'support/phone.dart';
import 'support/settings.dart';
import 'support/show.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  /// A widget test stops the clock. Opening a database and ending a stream
  /// need the real one, so both happen in `runAsync`.
  Future<AppDatabase> database(WidgetTester tester, {String? theme}) async {
    final db = memoryDatabase();
    await tester.runAsync(
      () => db.customStatement('UPDATE app_settings SET theme = ?', [
        theme ?? 'system',
      ]),
    );
    return db;
  }

  /// Starts the real app and draws one picture.
  Future<void> startWith(WidgetTester tester, AppDatabase db) async {
    late Widget app;
    await tester.runAsync(
      () => startApp(
        () async => db,
        () async => FakePhone().asPhone,
        show: (widget) => app = widget,
        now: testNow,
      ),
    );
    await tester.pumpWidget(app);
  }

  Future<AppDatabase> start(WidgetTester tester, {String? theme}) async {
    final db = await database(tester, theme: theme);
    await startWith(tester, db);
    await tester.pumpAndSettle();
    return db;
  }

  Brightness shown(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  group('S3: theme', () {
    testWidgets('a choice is shown at once and stored', (tester) async {
      final db = await start(tester);
      expect(shown(tester), Brightness.light);
      await openSettings(tester);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(shown(tester), Brightness.dark);
      expect((await db.select(db.appSettings).getSingle()).theme, 'dark');
    });

    testWidgets('the first picture already has the stored theme', (
      tester,
    ) async {
      await startWith(tester, await database(tester, theme: 'dark'));
      expect(shown(tester), Brightness.dark);
      await tester.pumpAndSettle();
    });

    testWidgets('"like the phone" follows the phone while the app is open', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await start(tester);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(shown(tester), Brightness.dark);
    });

    testWidgets('a chosen theme does not follow the phone', (tester) async {
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await start(tester, theme: 'light');
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expect(shown(tester), Brightness.light);
    });

    testWidgets('W8: a failed save is explained, every time', (tester) async {
      final db = await start(tester);
      await db.customStatement('PRAGMA query_only = ON');
      await openSettings(tester);
      const message = 'This could not be saved. Nothing was changed.';
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Dark'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(message), findsOneWidget);
        expect(shown(tester), Brightness.light);
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
        expect(find.text(message), findsNothing);
      }
    });
  });

  group('navigation', () {
    void go(WidgetTester tester, String to) =>
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go(to);
    Finder title(String text) =>
        find.descendant(of: find.byType(AppBar), matching: find.text(text));

    testWidgets('W10: a phone has the tabs at the bottom', (tester) async {
      tester.useScreen(360, 640);
      await start(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();
      expect(title('Accounts'), findsOneWidget);
    });

    testWidgets('W10: a wide screen has them at the side', (tester) async {
      tester.useScreen(600, 900);
      await start(tester);
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await tester.tap(find.text('Transactions'));
      await tester.pumpAndSettle();
      expect(title('Transactions'), findsOneWidget);
    });

    testWidgets('W9: with 200% text on a small phone held sideways, every tab '
        'can be reached', (tester) async {
      tester.useScreen(640, 320, textScale: 2);
      await start(tester);
      await tester.ensureVisible(find.text('Accounts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accounts'));
      await tester.pumpAndSettle();
      expect(title('Accounts'), findsOneWidget);
    });

    testWidgets('back leads from another tab to Home, and then out', (
      tester,
    ) async {
      await start(tester);
      go(tester, Routes.accounts);
      await tester.pumpAndSettle();
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(title('Home'), findsOneWidget);
      expect(await tester.binding.handlePopRoute(), isFalse);
    });

    testWidgets('settings lie over the tab and lead back to it', (
      tester,
    ) async {
      await start(tester);
      go(tester, Routes.transactions);
      await tester.pumpAndSettle();
      await openSettings(tester);
      expect(title('Settings'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(title('Transactions'), findsOneWidget);
    });

    testWidgets('an unknown address is explained and leads to Home', (
      tester,
    ) async {
      await start(tester);
      go(tester, '/nowhere');
      await tester.pumpAndSettle();
      expect(find.text('This page does not exist'), findsOneWidget);
      await tester.tap(find.text('Go to Home'));
      await tester.pumpAndSettle();
      expect(title('Home'), findsOneWidget);
    });
  });

  group('start fails', () {
    testWidgets('"Try again" starts the app once the problem is gone', (
      tester,
    ) async {
      final db = await database(tester);
      var works = false;
      Future<AppDatabase> open() async =>
          works ? db : throw const FileSystemException('full');
      late Widget shown;
      var starts = 0;
      Future<void> settle() async {
        // Lets the start run on the real clock, step by step.
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpWidget(shown);
        }
        await tester.pumpAndSettle();
      }

      await tester.runAsync(
        () => startApp(
          open,
          () async => FakePhone().asPhone,
          show: (app) {
            shown = app;
            starts++;
          },
        ),
      );
      await settle();
      expect(find.text('Your data could not be opened'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await settle();
      expect(starts, 2);
      expect(find.text('Your data could not be opened'), findsOneWidget);

      works = true;
      await tester.tap(find.text('Try again'));
      await settle();
      expect(find.byType(SpendWiseApp), findsOneWidget);
    });

    test('a damaged file stays as it is', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final folder = Directory.systemTemp.createTempSync('spendwise');
      addTearDown(() => folder.deleteSync(recursive: true));
      final file = File('${folder.path}/spendwise.sqlite')
        ..writeAsStringSync('this is not a database ' * 500);
      final before = file.readAsBytesSync();

      Widget? app;
      await startApp(
        () async => AppDatabase(NativeDatabase(file)),
        () async => FakePhone().asPhone,
        show: (widget) => app = widget,
      );
      expect(app, isA<StartFailedApp>());
      expect(file.readAsBytesSync(), before);
    });
  });

  /// One entry of each type, a photo and something archived, with the longest
  /// names and amounts.
  Future<void> prepare(TestData data) async {
    await data.fill();
    final long = 'An account with quite a long name for once'.substring(0, 40);
    for (final e in [
      entry(id: 'x', note: 'A note with some words', photos: ['a.jpg']),
      entry(details: const Transfer('bank'), paise: 1),
      entry(details: const Refund('books'), paise: 100, on: '2026-06-02'),
      entry(details: const Income('pay'), paise: 999999999999),
    ]) {
      await data.add(e);
    }
    ok(
      await data.recurring.save(
        plan(note: '', details: const Transfer('bank'), remind: true),
        testToday,
      ),
    );
    ok(
      await data.recurring.save(
        plan(
          id: 'daily',
          frequency: Frequency.daily,
          paise: 999999999999,
          end: '2027-07-31',
        ),
        testToday,
      ),
    );
    for (final (id, category, limit) in [
      ('all', null, 999999999999),
      ('snacks', 'snacks', 100),
      ('books', 'books', 25000),
    ]) {
      ok(
        await data.budgets.save(
          Budget(
            id: id,
            categoryId: category,
            createdAt: testNow(),
            limits: [
              for (final month in ['2026-05', '2026-12'])
                BudgetLimit(
                  month: YearMonth.parse(month),
                  onlyThisMonth: month == '2026-12',
                  limit: Money(limit),
                ),
            ],
          ),
        ),
      );
    }
    for (final (id, account, target) in [
      ('trip', 'bank', 999999999999),
      ('house', null, 100),
    ]) {
      ok(
        await data.goals.save(
          SavingsGoal(
            id: id,
            name: 'A goal with quite a long name $id',
            target: Money(target),
            targetDate: testToday,
            accountId: account,
            createdAt: testNow(),
          ),
        ),
      );
    }
    await data.add(
      entry(details: const Transfer('bank', goalId: 'trip'), paise: 100),
    );
    ok(
      await data.goals.saveContribution(
        GoalContribution(
          id: 'c',
          goalId: 'house',
          amount: Money.max,
          date: testToday,
          createdAt: testNow(),
        ),
      ),
    );
    final accounts = [
      for (final item in await data.accounts.balances()) item.account,
    ];
    ok(await data.accounts.save(accounts[1].withArchivedAt(testNow())));
    ok(
      await data.accounts.save(
        Account(
          id: 'long',
          name: long,
          type: AccountType.loan,
          openingBalance: const Money(-999999999999),
          createdAt: testNow(),
        ),
      ),
    );
    await data.db.customStatement(
      'UPDATE app_settings SET month_start_day = 25',
    );
  }

  group('W9: every page', () {
    for (final isDark in [false, true]) {
      for (final (width, height, scale) in [
        (320.0, 568.0, 1.0),
        (320.0, 568.0, 2.0),
        (568.0, 320.0, 2.0),
        (900.0, 700.0, 1.0),
      ]) {
        testWidgets('fits and can be used: ${isDark ? 'dark' : 'light'}, '
            '${width.round()} x ${height.round()}, '
            'text ${(scale * 100).round()}%', (tester) async {
          final app = TestApp(tester);
          tester.useScreen(width, height, textScale: scale);
          await app.start(
            prepare: (data) async {
              await prepare(data);
              if (isDark) {
                await data.db.customStatement(
                  "UPDATE app_settings SET theme = 'dark'",
                );
              }
            },
          );
          for (final page in _pages) {
            tester.useScreen(width, height, textScale: scale);
            await app.go(page);
            // Then a screen so high that nothing is hidden or cut off.
            tester.useScreen(width, 8000, textScale: scale);
            await app.settle();
            for (final guideline in [
              androidTapTargetGuideline,
              labeledTapTargetGuideline,
            ]) {
              await expectLater(
                tester,
                meetsGuideline(guideline),
                reason: page,
              );
            }
          }
        });
      }
    }
  });

  testWidgets('W12: every text comes from the translation file', (
    tester,
  ) async {
    final app = TestApp(tester);
    tester.useScreen(400, 8000);
    await app.start(prepare: prepare);
    // What the user typed, and what the app formats, is not translated.
    final own = await app.read(
      () async => {
        for (final item in await app.data.accounts.balances())
          item.account.name,
        for (final category in await app.data.categories.all()) category.name,
        'A note with some words',
        for (final one in await app.data.goals.watchAll().first) one.goal.name,
      },
    );
    final formatted = RegExp(
      r'^[−₹\d,.\s]*$|^(Mon|Tue|Wed|Thu|Fri|Sat|Sun)$|^\d+ [A-Z][a-z]{2}|'
      r'^[A-Z][a-z]+ \d{4}$|^Monday$|^\d+:\d+ [AP]M$|^Tab \d of \d$|^[A-Z][a-z]{2}$',
    );
    // The same pages again, in the test language.
    final router = createRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      provideDependencies(
        GetIt.instance,
        child: MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) =>
                  SettingsCubit(FakeSettingsRepository(), defaultSettings),
            ),
            BlocProvider(
              create: (context) => AppLockCubit(
                context.read(),
                context.read(),
                context.read(),
                context.read(),
                const LockOn(LockRecord(hash: '')),
              ),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: lightTheme,
            localizationsDelegates: const [
              _TestLanguage(),
              ...AppLocalizations.localizationsDelegates,
            ],
          ),
        ),
      ),
    );
    bool isFine(String text) => text
        .split(', ')
        .every(
          (part) =>
              part.startsWith('[') ||
              own.contains(part) ||
              formatted.hasMatch(part),
        );
    for (final page in _pages) {
      await app.go(page);
      final texts = [
        for (final text in tester.widgetList<Text>(find.byType(Text)))
          text.data ?? text.textSpan!.toPlainText(),
        for (final tip in tester.widgetList<Tooltip>(find.byType(Tooltip)))
          // The back button brings its own text, translated by Flutter.
          if (tip.message case final message? when message != 'Back') message,
        for (final semantics in tester.widgetList<Semantics>(
          find.byType(Semantics),
        ))
          ?semantics.properties.label,
      ];
      expect(texts, isNotEmpty);
      expect(texts.where((text) => !isFine(text)), isEmpty, reason: page);
    }
  });
}

final List<String> _pages = [
  Routes.home,
  Routes.transactions,
  Routes.filteredTransactions(
    account: 'wallet',
    category: 'snacks',
    from: '2026-07-01',
    until: '2026-08-01',
  ),
  Routes.filteredTransactions(category: 'nothing'),
  Routes.plan,
  Routes.newBudget,
  Routes.budget('all'),
  Routes.editBudget('all'),
  Routes.budget('nowhere'),
  Routes.goals,
  Routes.newGoal,
  Routes.goal('trip'),
  Routes.editGoal('trip'),
  Routes.contribute('trip'),
  Routes.goal('house'),
  Routes.contribute('house'),
  Routes.reports,
  Routes.recurringPlans,
  Routes.newRecurring,
  Routes.recurring('rent'),
  Routes.accounts,
  Routes.newTransaction(),
  Routes.transaction('x'),
  Routes.account('wallet'),
  Routes.newAccount,
  Routes.editAccount('wallet'),
  Routes.correctBalance('wallet'),
  Routes.settings,
  Routes.categories,
  Routes.security,
  Routes.backup,
  Routes.import,
  Routes.newCategory(),
  Routes.editCategory('snacks'),
  Routes.account('nowhere'),
  '/nowhere',
];

/// Writes the name of each text in brackets. A text without brackets stands in
/// the code, where nobody can translate it.
class _TestLanguage extends LocalizationsDelegate<AppLocalizations> {
  const new();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(_BracketTexts());

  @override
  bool shouldReload(_TestLanguage old) => false;
}

class _BracketTexts implements AppLocalizations {
  @override
  Object? noSuchMethod(Invocation invocation) => '[${invocation.memberName}]';
}
