import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/bootstrap.dart';
import 'package:spendwise/core/database/open_database.dart';
import 'package:spendwise/core/services/phone_photo_store.dart';

/// What both tests do with the real app: the real file, the background isolate
/// and no network.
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

Future<void> stop(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await GetIt.instance.reset();
}
