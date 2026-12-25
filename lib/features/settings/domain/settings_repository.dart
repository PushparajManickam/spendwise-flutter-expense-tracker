import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';

abstract interface class SettingsRepository {
  /// The stored settings, and again after every change.
  Stream<AppSettings> watch();

  Future<Result<void>> save(AppSettings settings);
}
