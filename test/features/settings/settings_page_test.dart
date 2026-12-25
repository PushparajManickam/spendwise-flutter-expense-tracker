import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/routing/routes.dart';

import '../../support/app.dart';
import '../../support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  testWidgets('S1: the change is explained first, then every month moves', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(page: Routes.settings);
    await app.tapText('First day of the month');
    await app.tapText('25');
    expect(find.text('Start each month on day 25?'), findsOneWidget);
    expect(find.textContaining('25 Jul to 24 Aug 2026'), findsOneWidget);
    await app.tapText('Cancel');
    expect(find.text('25'), findsNothing);

    await app.tapText('First day of the month');
    await app.tapText('25');
    await app.tapText('Change');
    expect(find.text('25'), findsOneWidget);
    await app.go(Routes.home);
    expect(find.text('25 Jul to 24 Aug 2026'), findsOneWidget);
  });

  testWidgets('S2: every calendar begins with the chosen day', (tester) async {
    final app = TestApp(tester);
    await app.start(page: Routes.settings);
    int first() =>
        MaterialLocalizations.of(tester.element(find.byType(Scaffold).last))
            .firstDayOfWeekIndex;
    expect(first(), DateTime.monday);
    await app.tapText('First day of the week');
    await app.tapText('Sunday');
    expect(find.text('Sunday'), findsOneWidget);
    expect(first(), 0);
  });
}
