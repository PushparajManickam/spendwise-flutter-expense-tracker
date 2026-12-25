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
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/settings/presentation/settings_cubit.dart';
import 'package:spendwise/l10n/app_localizations.dart';

import 'support/database.dart';
import 'support/fonts.dart';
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
      () => startApp(() async => db, show: (widget) => app = widget),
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
        show: (widget) => app = widget,
      );
      expect(app, isA<StartFailedApp>());
      expect(file.readAsBytesSync(), before);
    });
  });

  group('W9: every page', () {
    for (final theme in ['light', 'dark']) {
      for (final (width, height, scale) in [
        (320.0, 568.0, 1.0),
        (320.0, 568.0, 2.0),
        (568.0, 320.0, 2.0),
        (900.0, 700.0, 1.0),
      ]) {
        testWidgets('fits and can be used: $theme, ${width.round()} x '
            '${height.round()}, text ${(scale * 100).round()}%', (
          tester,
        ) async {
          tester.useScreen(width, height, textScale: scale);
          await start(tester, theme: theme);
          final router = GoRouter.of(
            tester.element(find.byType(Scaffold).first),
          );
          for (final page in _pages) {
            router.go(page);
            await tester.pumpAndSettle();
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
              reason: page,
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
              reason: page,
            );
          }
        });
      }
    }
  });

  testWidgets('every text comes from the translation file', (tester) async {
    final router = createRouter();
    addTearDown(router.dispose);
    final settings = FakeSettingsRepository();
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => SettingsCubit(settings, defaultSettings),
        child: MaterialApp.router(
          routerConfig: router,
          theme: lightTheme,
          localizationsDelegates: const [
            _TestLanguage(),
            ...AppLocalizations.localizationsDelegates,
          ],
        ),
      ),
    );
    for (final page in _pages) {
      router.go(page);
      await tester.pumpAndSettle();
      final texts = tester.widgetList<Text>(find.byType(Text));
      expect(texts, isNotEmpty);
      for (final text in texts) {
        expect(text.data, matches(r'^\[.*\]$'), reason: page);
      }
      for (final tip in tester.widgetList<Tooltip>(find.byType(Tooltip))) {
        // The back button brings its own text, translated by Flutter.
        if (tip.message != 'Back') {
          expect(tip.message, matches(r'^\[.*\]$'), reason: page);
        }
      }
    }
  });
}

const List<String> _pages = [
  Routes.home,
  Routes.transactions,
  Routes.accounts,
  Routes.settings,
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
