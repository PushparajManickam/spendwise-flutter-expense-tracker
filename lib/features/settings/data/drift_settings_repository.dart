import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart' hide AppSettings;
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';

/// Keeps the settings in the only row of `app_settings`.
final class const DriftSettingsRepository(
  final AppDatabase _db,
  final Clock _now,
) implements SettingsRepository {
  @override
  Stream<AppSettings> watch() => _db
      .select(_db.appSettings)
      .watchSingle()
      .map(
        (row) => AppSettings(
          // The table accepts only the names of this enum.
          theme: ThemeChoice.values.byName(row.theme),
          monthStartDay: row.monthStartDay,
          weekStartDay: row.weekStartDay,
          reminderMinute: row.reminderMinute,
        ),
      );

  @override
  Future<Result<void>> save(AppSettings settings) => guard(
    () => _db
        .update(_db.appSettings)
        .write(
          AppSettingsCompanion(
            theme: Value(settings.theme.name),
            monthStartDay: Value(settings.monthStartDay),
            weekStartDay: Value(settings.weekStartDay),
            reminderMinute: Value(settings.reminderMinute),
            updatedAt: Value(_now().millisecondsSinceEpoch),
          ),
        ),
  );
}
