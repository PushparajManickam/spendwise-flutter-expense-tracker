import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/constants/built_in_categories.dart';
import 'package:spendwise/core/routing/routes.dart';

import '../../support/app.dart';
import '../../support/entries.dart';
import '../../support/fonts.dart';

void main() {
  setUpAll(loadFonts);
  tearDown(GetIt.instance.reset);

  testWidgets('D2, D3, D4: a new category gets its icon and colour', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(page: Routes.categories);
    await app.tapText('Add income category');
    expect(find.text('For income'), findsOneWidget);
    await app.type('Name', 'Pension');
    await app.tap(find.bySemanticsLabel('Teal'));
    await app.tap(find.bySemanticsLabel('Bank notes'));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Teal')),
      isSemantics(isChecked: true, isInMutuallyExclusiveGroup: true),
    );
    await app.tapText('Save');
    expect(app.title('Categories'), findsOneWidget);
    final all = await app.read(app.data.categories.all);
    final added = all.firstWhere((category) => category.name == 'Pension');
    expect(added.look, (name: 'Pension', icon: 'salary', color: 'teal'));
    expect(added.kind.name, 'income');
  });

  testWidgets('D2: a used category is archived, an unused one deleted', (
    tester,
  ) async {
    final app = TestApp(tester);
    await app.start(
      prepare: (data) async {
        await data.fill();
        await data.add(entry());
      },
      page: Routes.categories,
    );
    await app.tapText('Snacks');
    expect(find.text('Delete'), findsNothing);
    await app.tapText('Archive');
    await app.expectText('Archived');
    await app.tapText('Books');
    await app.tapText('Delete');
    await app.tap(find.widgetWithText(FilledButton, 'Delete'));
    expect(app.title('Categories'), findsOneWidget);
    expect(find.text('Books'), findsNothing);
  });

  testWidgets('the categories of the app cannot be opened', (tester) async {
    final app = TestApp(tester);
    await app.start(page: Routes.categories);
    await app.tapText('Balance correction');
    expect(app.title('Categories'), findsOneWidget);
    await app.go(Routes.editCategory(correctionIncomeId));
    expect(find.text('This does not exist any more'), findsOneWidget);
  });
}
