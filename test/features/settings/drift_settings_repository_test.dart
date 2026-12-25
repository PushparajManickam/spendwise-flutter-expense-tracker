import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart' hide AppSettings;
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/settings/data/drift_settings_repository.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';

import '../../support/database.dart';
import '../../support/settings.dart';

void main() {
  late AppDatabase db;
  late DriftSettingsRepository repository;
  final now = DateTime.utc(2026, 7, 28, 9);
  setUp(() {
    db = memoryDatabase();
    repository = DriftSettingsRepository(db, () => now);
  });
  tearDown(() => db.close());

  test('a new user has the default settings', () async {
    expect(await repository.watch().first, defaultSettings);
  });

  for (final theme in ThemeChoice.values) {
    test('S3: the theme "${theme.name}" is stored and read again', () async {
      final result = await repository.save(
        defaultSettings.copyWith(theme: theme),
      );
      expect(result, isA<Ok<void>>());
      expect((await repository.watch().first).theme, theme);
    });
  }

  test('S3: whoever watches gets the change', () async {
    final seen = expectLater(
      repository.watch().map((settings) => settings.theme),
      emitsInOrder([ThemeChoice.system, ThemeChoice.dark]),
    );
    await repository.watch().first;
    await repository.save(defaultSettings.copyWith(theme: ThemeChoice.dark));
    await seen;
  });

  test('the time of the change comes from the clock', () async {
    await repository.save(defaultSettings);
    final row = await db.select(db.appSettings).getSingle();
    expect(row.updatedAt, now.millisecondsSinceEpoch);
  });

  test('W8: a database error becomes a failure and changes nothing', () async {
    await repository.watch().first;
    await db.customStatement('PRAGMA query_only = ON');
    final result = await repository.save(
      defaultSettings.copyWith(theme: ThemeChoice.dark),
    );
    expect(
      result,
      isA<Err<void>>().having(
        (error) => error.failure,
        'failure',
        isA<StorageFailed>(),
      ),
    );
    expect(await repository.watch().first, defaultSettings);
  });
}
