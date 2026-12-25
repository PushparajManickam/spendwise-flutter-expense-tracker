import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/bootstrap.dart';

import 'entries.dart';
import 'notifications.dart';
import 'phone.dart';
import 'photos.dart';
import 'show.dart';

/// Works with the whole app: real pages, real Cubits and a real database in
/// memory. Only the phone's camera and clock are replaced.
///
/// A widget test stops the clock. Opening a database needs the real one, so
/// everything outside of the screen happens in `runAsync`.
class TestApp {
  /// On a screen of the size of a phone.
  new(this.tester) {
    tester.useScreen(400, 800);
  }

  final WidgetTester tester;
  final data = TestData();
  final phone = FakePhone();
  FakePhotoStore get photos => phone.photos;
  FakeNotifications get notifications => phone.notifications;

  /// The clock of the phone. A test can move it.
  DateTime time = testNow();

  /// Starts the app after [prepare] and waits for the first page.
  Future<void> start({
    Future<void> Function(TestData data)? prepare,
    String? page,
  }) async {
    late Widget app;
    await tester.runAsync(() async {
      await prepare?.call(data);
      await startApp(
        () async => data.db,
        () async => phone.asPhone,
        show: (widget) => app = widget,
        now: () => time,
      );
    });
    await tester.pumpWidget(app);
    await settle();
    if (page != null) await go(page);
  }

  /// Lets the database answer, and draws until nothing moves.
  Future<void> settle() async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(pumpEventQueue);
      await tester.pump();
      await _waitForWork();
      await tester.pumpAndSettle();
    }
  }

  /// Work in another isolate needs real time. A bar shows that it goes on.
  Future<void> _waitForWork() async {
    final bar = find.byWidgetPredicate(
      (widget) => widget is ProgressIndicator && widget.value == null,
    );
    for (var i = 0; i < 500 && bar.evaluate().isNotEmpty; i++) {
      await wait();
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  /// Lets files be written.
  Future<void> wait() => tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 10)),
  );

  /// Puts the app into the background and back to the front.
  Future<void> leaveAndReturn() async {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await settle();
  }

  Future<T> read<T>(Future<T> Function() query) async =>
      (await tester.runAsync(query)) as T;

  Future<void> go(String to) async {
    GoRouter.of(tester.element(find.byType(Scaffold).first)).go(to);
    await settle();
  }

  /// Scrolls the page on top until [target] is there. A list builds only what
  /// can be seen.
  Future<void> reveal(Finder target) async {
    await _scrollTo(target);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
  }

  Future<void> _scrollTo(Finder target) async {
    if (target.evaluate().isNotEmpty) return;
    final position = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(ListView).last,
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    for (var at = 0.0; ; at += 200) {
      position.jumpTo(at.clamp(0, position.maxScrollExtent));
      await tester.pump();
      if (target.evaluate().isNotEmpty || at > position.maxScrollExtent) return;
    }
  }

  Future<void> tap(Finder target) async {
    await reveal(target);
    await tester.tap(target);
    await settle();
  }

  Future<void> tapText(String text) async {
    await _scrollTo(find.text(text));
    await tap(find.text(text).last);
  }

  Future<void> expectText(String text) async {
    await reveal(find.text(text));
    expect(find.text(text), findsOneWidget);
  }

  Future<void> type(String label, String text) async {
    await tester.enterText(field(label), text);
    await settle();
  }

  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await settle();
  }

  Finder field(String label) => find.ancestor(
    of: find.text(label).last,
    matching: find.byType(TextField),
  );

  /// The title of the page on top.
  Finder title(String text) =>
      find.descendant(of: find.byType(AppBar), matching: find.text(text));
}
