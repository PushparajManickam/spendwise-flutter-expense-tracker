import 'dart:async';

import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';

const defaultSettings = AppSettings(
  theme: ThemeChoice.system,
  monthStartDay: 1,
  weekStartDay: 1,
  reminderMinute: 540,
);

/// Keeps the settings in memory. With a [failure], nothing can be saved.
class FakeSettingsRepository implements SettingsRepository {
  final StreamController<AppSettings> _changes = StreamController.broadcast();
  AppSettings stored = defaultSettings;
  Failure? failure;

  @override
  Stream<AppSettings> watch() async* {
    yield stored;
    yield* _changes.stream;
  }

  @override
  Future<Result<void>> save(AppSettings settings) async {
    if (failure case final failure?) return Err(failure);
    stored = settings;
    _changes.add(settings);
    return const Ok(null);
  }

  Future<void> close() => _changes.close();
}
