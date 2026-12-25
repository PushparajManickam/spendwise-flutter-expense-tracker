import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';
import 'package:spendwise/features/settings/presentation/settings_cubit.dart';

import '../../support/settings.dart';

void main() {
  late FakeSettingsRepository repository;
  setUp(() => repository = FakeSettingsRepository());
  tearDown(() => repository.close());

  const failed = SettingsState(defaultSettings, failure: StorageFull());
  SettingsState shown(ThemeChoice theme) =>
      SettingsState(defaultSettings.copyWith(theme: theme));

  blocTest<SettingsCubit, SettingsState>(
    'S3: shows the new theme once it is stored',
    build: () => SettingsCubit(repository, defaultSettings),
    act: (cubit) =>
        cubit.change(defaultSettings.copyWith(theme: ThemeChoice.dark)),
    skip: 1, // The first state repeats the stored settings.
    expect: () => [shown(ThemeChoice.dark)],
  );

  blocTest<SettingsCubit, SettingsState>(
    'S3: after two quick taps, the shown theme is the stored one',
    build: () => SettingsCubit(repository, defaultSettings),
    act: (cubit) => Future.wait([
      cubit.change(defaultSettings.copyWith(theme: ThemeChoice.dark)),
      cubit.change(defaultSettings.copyWith(theme: ThemeChoice.light)),
    ]),
    verify: (cubit) {
      expect(repository.stored.theme, ThemeChoice.light);
      expect(cubit.state, SettingsState(repository.stored));
    },
  );

  blocTest<SettingsCubit, SettingsState>(
    'W8: a theme that cannot be saved is not shown, and every try reports it',
    setUp: () => repository.failure = const StorageFull(),
    build: () => SettingsCubit(repository, defaultSettings),
    act: (cubit) async {
      await cubit.change(defaultSettings.copyWith(theme: ThemeChoice.dark));
      await cubit.change(defaultSettings.copyWith(theme: ThemeChoice.dark));
    },
    skip: 1,
    expect: () => [failed, const SettingsState(defaultSettings), failed],
  );
}
