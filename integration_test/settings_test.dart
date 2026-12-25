import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/bootstrap.dart';
import 'package:spendwise/core/database/open_database.dart';
import 'package:spendwise/core/services/phone_photo_store.dart';

/// Runs on a phone, with the real file, the real plugin and the background
/// isolate. The theme is "like the phone" again at the end.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> start(WidgetTester tester) async {
    late Widget app;
    await startApp(
      openDatabase,
      PhonePhotoStore.open,
      show: (widget) => app = widget,
    );
    // A new key, so that nothing of the last run stays in memory.
    await tester.pumpWidget(KeyedSubtree(key: UniqueKey(), child: app));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String theme) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(theme));
    await tester.pumpAndSettle();
  }

  Future<void> stop(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await GetIt.instance.reset();
  }

  Brightness shown(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

  testWidgets('S3: the theme is still there after a restart', (tester) async {
    for (final (name, brightness) in [
      ('Dark', Brightness.dark),
      ('Light', Brightness.light),
    ]) {
      await start(tester);
      await choose(tester, name);
      expect(shown(tester), brightness);
      await stop(tester);

      await start(tester);
      expect(shown(tester), brightness);
      await choose(tester, 'Like the phone');
      await stop(tester);
    }
  });
}
