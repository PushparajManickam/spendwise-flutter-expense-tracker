import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Lets every calendar begin with the day from the settings. Material takes
/// that day from the language, so the change has to happen there.
///
/// The app has English texts only. Another language needs its own version.
class const WeekStart(final int _weekday)
    extends LocalizationsDelegate<MaterialLocalizations> {
  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture(_Localizations(_weekday));

  @override
  bool shouldReload(WeekStart old) => old._weekday != _weekday;
}

class const _Localizations(final int _weekday)
    extends DefaultMaterialLocalizations {
  /// 0 is Sunday here.
  @override
  int get firstDayOfWeekIndex => _weekday % 7;
}
