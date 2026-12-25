import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/l10n/app_localizations.dart';

extension Show on WidgetTester {
  /// A screen of this size. Without it, a test runs on 800 x 600, which is
  /// wider than any phone.
  void useScreen(double width, double height, {double textScale = 1}) {
    view
      ..devicePixelRatio = 2
      ..physicalSize = Size(width, height) * 2;
    platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(view.reset);
    addTearDown(platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Shows one widget with the theme and the texts of the app.
  Future<void> show(Widget widget, {ThemeData? theme}) => pumpWidget(
    MaterialApp(
      theme: theme ?? lightTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: widget),
    ),
  );
}
