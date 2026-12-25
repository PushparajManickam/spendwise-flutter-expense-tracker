import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_colors.dart';
import 'package:spendwise/core/theme/app_sizes.dart';

final ThemeData lightTheme = _theme(lightScheme, AppColors.light);
final ThemeData darkTheme = _theme(darkScheme, AppColors.dark);

/// How an amount looks: a little wider than normal text, and with digits of
/// equal width, so that amounts in a list line up like in an account book.
const amountStyle = TextStyle(
  fontWeight: .w600,
  fontVariations: [FontVariation('wdth', 112)],
  fontFeatures: [FontFeature.tabularFigures()],
);

ThemeData _theme(ColorScheme scheme, AppColors colors) {
  const control = RoundedRectangleBorder(
    borderRadius: .all(.circular(AppSizes.controlCorner)),
  );
  const sheet = RoundedRectangleBorder(
    borderRadius: .all(.circular(AppSizes.sheetCorner)),
  );
  const buttonSize = Size(64, AppSizes.touch);

  return ThemeData(
    colorScheme: scheme,
    extensions: [colors],
    // An Indian type family. It has the rupee sign, and it can get wider
    // without looking stretched. The file is part of the app.
    fontFamily: 'Anek Latin',
    textTheme: const TextTheme(
      displaySmall: TextStyle(fontWeight: .w600),
      titleLarge: TextStyle(fontSize: 24, fontWeight: .w600),
      titleMedium: TextStyle(fontSize: 18, fontWeight: .w600),
      titleSmall: TextStyle(fontWeight: .w600),
      labelLarge: TextStyle(fontSize: 16, fontWeight: .w600),
    ),
    appBarTheme: const AppBarThemeData(centerTitle: false),
    cardTheme: const CardThemeData(elevation: 0, shape: sheet),
    dialogTheme: const DialogThemeData(shape: sheet),
    dividerTheme: const DividerThemeData(space: 1, thickness: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, shape: control),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: buttonSize, shape: control),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: buttonSize, shape: control),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainer,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: .floating),
  );
}
