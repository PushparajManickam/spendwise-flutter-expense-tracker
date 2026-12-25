import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_colors.dart';
import 'package:spendwise/l10n/app_localizations.dart';

/// Short access to texts and theme.
extension BuildContextX on BuildContext {
  AppLocalizations get texts => AppLocalizations.of(this);
  ColorScheme get scheme => ColorScheme.of(this);
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  TextTheme get textStyles => TextTheme.of(this);
}
