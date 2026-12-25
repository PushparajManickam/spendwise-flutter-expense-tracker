import 'package:get_it/get_it.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/settings/data/drift_settings_repository.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';

/// The only list of "this interface, that class".
void configureDependencies(
  GetIt di, {
  required AppDatabase database,
  required Clock now,
}) => di
  ..registerSingleton<AppDatabase>(database, dispose: (db) => db.close())
  ..registerLazySingleton<SettingsRepository>(
    () => DriftSettingsRepository(di(), now),
  );
