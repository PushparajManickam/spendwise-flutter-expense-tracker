import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';

/// The stored settings, and why the last change was not saved.
final class const SettingsState(
  final AppSettings settings, {
  final Failure? failure,
}) extends Equatable {
  @override
  List<Object?> get props => [settings, failure];
}

/// Holds the settings for the whole app.
///
/// It shows only what is stored. So a choice that could not be saved never
/// looks as if it had been.
class SettingsCubit extends Cubit<SettingsState> {
  /// [first] is read before the app is shown. So the first picture already has
  /// the right theme.
  new(this._repository, AppSettings first) : super(SettingsState(first)) {
    _stored = _repository.watch().listen(
      (settings) => emit(SettingsState(settings)),
      onError: addError,
    );
  }

  final SettingsRepository _repository;
  late final StreamSubscription<AppSettings> _stored;

  Future<void> changeTheme(ThemeChoice theme) async {
    // Without this, a second failure would equal the first, and the screen
    // would say nothing.
    emit(SettingsState(state.settings));
    final result = await _repository.save(
      state.settings.copyWith(theme: theme),
    );
    if (isClosed) return;
    if (result case Err(:final failure)) {
      emit(SettingsState(state.settings, failure: failure));
    }
  }

  @override
  Future<void> close() async {
    await _stored.cancel();
    await super.close();
  }
}
