import 'package:equatable/equatable.dart';

/// Which of the two themes the app uses.
enum ThemeChoice { system, light, dark }

/// What the user has chosen for the whole app.
final class const AppSettings({
  required final ThemeChoice theme,

  /// The day a month begins for the user, 1 to 28. For example payday.
  required final int monthStartDay,

  /// 1 is Monday and 7 is Sunday, as in [DateTime.weekday].
  required final int weekStartDay,
}) extends Equatable {
  AppSettings copyWith({
    ThemeChoice? theme,
    int? monthStartDay,
    int? weekStartDay,
  }) => AppSettings(
    theme: theme ?? this.theme,
    monthStartDay: monthStartDay ?? this.monthStartDay,
    weekStartDay: weekStartDay ?? this.weekStartDay,
  );

  @override
  List<Object?> get props => [theme, monthStartDay, weekStartDay];
}
