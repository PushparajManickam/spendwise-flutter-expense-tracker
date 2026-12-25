import 'package:material_ui/material_ui.dart';

/// Light: blue ink on the pale green paper of an account book.
const lightScheme = ColorScheme(
  brightness: .light,
  // Pages, and the sheets that lie on them.
  surface: Color(0xFFF1F5EC),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFFFFFFF),
  surfaceContainer: Color(0xFFFFFFFF),
  surfaceContainerHigh: Color(0xFFFFFFFF),
  surfaceContainerHighest: Color(0xFFE2E9DA),
  // Texts, frames and lines.
  onSurface: Color(0xFF1C2148),
  onSurfaceVariant: Color(0xFF4D5379),
  outline: Color(0xFF767B9C),
  outlineVariant: Color(0xFFCBD5C2),
  // Buttons, links and everything that is chosen.
  primary: Color(0xFF2C378F),
  onPrimary: Color(0xFFFFFFFF),
  secondary: Color(0xFF4D5379),
  onSecondary: Color(0xFFFFFFFF),
  // The chosen tab: marigold.
  secondaryContainer: Color(0xFFFFC23D),
  onSecondaryContainer: Color(0xFF1C2148),
  // Red ink is for mistakes, not for spending.
  error: Color(0xFFA3281F),
  onError: Color(0xFFFFFFFF),
  // Short messages at the bottom.
  inverseSurface: Color(0xFF1C2148),
  onInverseSurface: Color(0xFFF1F5EC),
  inversePrimary: Color(0xFFFFC23D),
);

/// Dark: the ink becomes the page.
const darkScheme = ColorScheme(
  brightness: .dark,
  surface: Color(0xFF14183A),
  surfaceContainerLowest: Color(0xFF1D2249),
  surfaceContainerLow: Color(0xFF1D2249),
  surfaceContainer: Color(0xFF1D2249),
  surfaceContainerHigh: Color(0xFF262C58),
  surfaceContainerHighest: Color(0xFF2F3665),
  onSurface: Color(0xFFEDF3E6),
  onSurfaceVariant: Color(0xFFB4BBD6),
  outline: Color(0xFF8289B2),
  outlineVariant: Color(0xFF363D6E),
  primary: Color(0xFFBFC8FF),
  onPrimary: Color(0xFF1A2060),
  secondary: Color(0xFFB4BBD6),
  onSecondary: Color(0xFF1C2148),
  secondaryContainer: Color(0xFFFFC23D),
  onSecondaryContainer: Color(0xFF1C2148),
  error: Color(0xFFFFB3A7),
  onError: Color(0xFF5A0F09),
  inverseSurface: Color(0xFFEDF3E6),
  onInverseSurface: Color(0xFF1C2148),
  inversePrimary: Color(0xFF2C378F),
);

/// Colours with a meaning that Material has no name for.
@immutable
class const AppColors({
  required final Color income,
  required final Color totalLine,

  /// The bars of charts. They differ also for colour-blind people.
  required final Color incomeBar,
  required final Color spendingBar,
}) extends ThemeExtension<AppColors> {
  static const light = AppColors(
    income: Color(0xFF1D6B41),
    totalLine: Color(0xFFFFC23D),
    incomeBar: Color(0xFF2A8A57),
    spendingBar: Color(0xFF4A5BD0),
  );
  static const dark = AppColors(
    income: Color(0xFF8ADBA8),
    totalLine: Color(0xFFFFC23D),
    incomeBar: Color(0xFF2FA06A),
    spendingBar: Color(0xFF8492F5),
  );

  @override
  AppColors copyWith({
    Color? income,
    Color? totalLine,
    Color? incomeBar,
    Color? spendingBar,
  }) => AppColors(
    income: income ?? this.income,
    totalLine: totalLine ?? this.totalLine,
    incomeBar: incomeBar ?? this.incomeBar,
    spendingBar: spendingBar ?? this.spendingBar,
  );

  @override
  AppColors lerp(AppColors? other, double t) => other == null
      ? this
      : AppColors(
          income: Color.lerp(income, other.income, t)!,
          totalLine: Color.lerp(totalLine, other.totalLine, t)!,
          incomeBar: Color.lerp(incomeBar, other.incomeBar, t)!,
          spendingBar: Color.lerp(spendingBar, other.spendingBar, t)!,
        );
}
