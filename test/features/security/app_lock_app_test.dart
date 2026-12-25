import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/security/data/argon_pin_hasher.dart';
import 'package:spendwise/features/security/data/secure_lock_store.dart';
import 'package:spendwise/features/security/domain/app_lock.dart';

import '../../support/app.dart';
import '../../support/entries.dart';
import '../../support/fonts.dart';
import '../../support/show.dart';

const _pin = '482913';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  /// Erasing deletes files, and no bar shows it.
  Future<void> calculate(TestApp app) async {
    for (var i = 0; i < 20; i++) {
      await app.wait();
      await app.tester.pump();
    }
    await app.settle();
  }

  Future<void> enter(TestApp app, String pin) async {
    await app.tester.enterText(find.byType(TextField).last, pin);
    await app.settle();
  }

  /// The app with a PIN, as it looks at the next start.
  Future<TestApp> locked(
    WidgetTester tester, {
    bool biometrics = false,
    void Function(TestApp app)? change,
  }) async {
    final app = TestApp(tester);
    app.phone.lock.biometrics = biometrics;
    await tester.runAsync(() async {
      final lock = AppLock(
        SecureLockStore(app.phone.secureStore, app.phone.lockFile),
        const ArgonPinHasher(),
        testNow,
      );
      await lock.setPin(_pin);
      if (biometrics) await lock.setBiometrics(isOn: true);
    });
    change?.call(app);
    await app.start(prepare: (data) => data.fill());
    return app;
  }

  testWidgets('I1: a start with a lock shows nothing but the lock', (
    tester,
  ) async {
    final app = await locked(tester);
    expect(find.text('SpendWise is locked'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Home')), findsNothing);
    await enter(app, '000000');
    expect(find.text('Wrong PIN. Try again.'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    await enter(app, _pin);
    expect(find.text('SpendWise is locked'), findsNothing);
    expect(app.title('Home'), findsOneWidget);
  });

  testWidgets('I1: after five wrong attempts there is no field any more', (
    tester,
  ) async {
    final app = await locked(tester);
    for (var i = 0; i < 5; i++) {
      await enter(app, '000000');
    }
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('Too many wrong attempts'), findsOneWidget);
    app.time = app.time.add(const Duration(seconds: 31));
    await tester.pump(const Duration(seconds: 1));
    await enter(app, _pin);
    expect(app.title('Home'), findsOneWidget);
  });

  testWidgets('I4: one minute away locks, and a half-filled form survives', (
    tester,
  ) async {
    final app = await locked(tester);
    await enter(app, _pin);
    await app.go(Routes.newTransaction());
    await app.type('Amount', '123');

    Future<void> leave(Duration time) async {
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      app.time = app.time.add(time);
      [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await app.settle();
    }

    await leave(const Duration(seconds: 59));
    expect(find.text('SpendWise is locked'), findsNothing);
    await leave(const Duration(seconds: 60));
    expect(find.text('SpendWise is locked'), findsOneWidget);
    expect(find.text('123'), findsNothing);

    // The back button must not close the form below.
    final closed = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        closed.add(call.method);
        return null;
      },
    );
    await app.back();
    expect(closed, contains('SystemNavigator.pop'));
    expect(find.text('SpendWise is locked'), findsOneWidget);

    await enter(app, _pin);
    expect(find.text('123'), findsOneWidget);
    // A clock that went back is suspicious.
    await leave(const Duration(minutes: -5));
    expect(find.text('SpendWise is locked'), findsOneWidget);
  });

  testWidgets('I2: a finger opens the app by itself', (tester) async {
    final app = await locked(tester, biometrics: true);
    expect(app.phone.lock.asked, 1);
    expect(app.title('Home'), findsOneWidget);
  });

  testWidgets('I2: a wrong finger leaves the PIN', (tester) async {
    final app = await locked(
      tester,
      biometrics: true,
      change: (app) => app.phone.lock.answer = false,
    );
    expect(find.text('SpendWise is locked'), findsOneWidget);
    await app.tapText('Use fingerprint or face');
    expect(app.phone.lock.asked, 2);
    await enter(app, _pin);
    expect(app.title('Home'), findsOneWidget);
  });

  testWidgets(
    'I1: forgotten without biometrics means erase, after a question',
    (tester) async {
      final app = await locked(tester);
      await app.tapText('PIN forgotten?');
      expect(find.text('Erase all data?'), findsOneWidget);
      await app.back();
      expect(find.text('Erase all data?'), findsNothing);
      expect(find.text('SpendWise is locked'), findsOneWidget);
      await app.tapText('PIN forgotten?');
      await app.tapText('Erase everything');
      await calculate(app);
      expect(app.title('Home'), findsOneWidget);
      expect(app.phone.secureStore.text, isNull);
      expect(app.phone.privacy.isHidden, isFalse);
      final names = await app.read(
        () async => [
          for (final item in await app.data.accounts.balances())
            item.account.name,
        ],
      );
      expect(names, ['Cash']);
    },
  );

  testWidgets('an unreadable PIN: the owner of the phone chooses a new one', (
    tester,
  ) async {
    final app = await locked(
      tester,
      change: (app) {
        app.phone.secureStore.isBroken = true;
        app.phone.lock.screenLock = true;
      },
    );
    expect(find.textContaining('cannot read your PIN'), findsOneWidget);
    app.phone.lock.answer = false;
    await app.tapText('Choose a new PIN');
    expect(find.byType(TextField), findsNothing);
    app.phone.lock.answer = true;
    await app.tapText('Choose a new PIN');
    await app.type('New PIN', '777123');
    await app.type('Repeat the PIN', '777123');
    await app.tapText('Save');
    await calculate(app);
    expect(app.title('Home'), findsOneWidget);
  });

  testWidgets('I3: turning on needs the PIN twice, every change needs it', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(page: Routes.security);
    await app.tapText('App lock');
    await app.type('New PIN', '1234');
    await app.tapText('Save');
    expect(find.text('The PIN needs 6 digits.'), findsOneWidget);
    await app.type('New PIN', _pin);
    await app.type('Repeat the PIN', '482914');
    expect(find.text('The two PINs are different.'), findsOneWidget);
    await app.type('Repeat the PIN', _pin);
    await app.tapText('Save');
    await calculate(app);
    expect(find.text('Change PIN'), findsOneWidget);
    expect(app.phone.privacy.isHidden, isTrue);

    await app.tapText('Fingerprint or face');
    expect(find.textContaining('First set up a fingerprint'), findsOneWidget);
    app.phone.lock.biometrics = true;
    await app.tapText('Fingerprint or face');
    await enter(app, _pin);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile).last).value,
      isTrue,
    );

    await app.tapText('App lock');
    expect(find.text('Enter your PIN'), findsOneWidget);
    await app.tapText('Cancel');
    expect(find.text('Change PIN'), findsOneWidget);
    await app.tapText('App lock');
    await enter(app, _pin);
    expect(find.text('Change PIN'), findsNothing);
    expect(app.phone.secureStore.text, isNull);
    expect(app.phone.privacy.isHidden, isFalse);
  });

  for (final (width, height) in [(320.0, 568.0), (568.0, 320.0)]) {
    testWidgets('W9: the lock fits with 200% text on $width x $height', (
      tester,
    ) async {
      final app = await locked(
        tester,
        biometrics: true,
        change: (app) {
          app.phone.lock.answer = false;
          tester.useScreen(width, height, textScale: 2);
        },
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.ensureVisible(find.text('PIN forgotten?'));
      app.phone.lock.answer = true;
      await tester.tap(find.text('PIN forgotten?'));
      await app.settle();
      expect(find.text('Choose a new PIN'), findsOneWidget);
    });
  }
}
