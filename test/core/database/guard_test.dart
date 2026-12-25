import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/database/open_database.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';

import '../../support/database.dart';

/// Real errors from real SQLite, once in the same isolate and once from the
/// background isolate that the app uses.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('spendwise'));
  tearDown(() => folder.deleteSync(recursive: true));

  for (final (place, open) in <(String, AppDatabase Function())>[
    ('same isolate', memoryDatabase),
    (
      'background isolate',
      () => AppDatabase(openFile(File('${folder.path}/a.sqlite'))),
    ),
  ]) {
    group('$place:', () {
      late AppDatabase db;
      setUp(() => db = open());
      tearDown(() => db.close());

      Future<Object> run(Future<Object?> Function() write) async =>
          switch (await guard(write)) {
            Ok(:final value) => value!,
            Err(:final failure) => failure,
          };

      test('a write that works gives its value', () async {
        expect(await run(() async => 42), 42);
      });

      test('a name that is taken', () async {
        final result = await run(
          () => db.customInsert(
            'INSERT INTO accounts SELECT ?, upper(name), type, currency_code, '
            'opening_balance_minor, NULL, created_at, updated_at FROM accounts',
            variables: [const Variable('second')],
          ),
        );
        expect(result, isA<AlreadyExists>());
      });

      test('a category that an entry still needs', () async {
        await db.customStatement(
          'INSERT INTO transactions (id, type, amount_minor, occurred_on, '
          'account_id, category_id, created_at, updated_at) '
          "SELECT 'entry', 'expense', 100, '2026-12-24', accounts.id, "
          "categories.id, 1, 1 FROM accounts, categories WHERE icon = 'food'",
        );
        final result = await run(
          () => db.customUpdate("DELETE FROM categories WHERE icon = 'food'"),
        );
        expect(result, isA<StillInUse>());
      });

      // The error arrives in other wrappers for each way of writing.
      for (final way in ['one by one', 'in a transaction', 'as a batch']) {
        test('a phone without space, $way', () async {
          final pages = await db.customSelect('PRAGMA page_count').getSingle();
          final count = pages.data.values.single;
          await db.customStatement('PRAGMA max_page_count = $count');
          final rows = [
            for (var i = 0; i < 500; i++)
              CategoriesCompanion.insert(
                id: '$i',
                kind: 'expense',
                name: '$i',
                icon: 'x' * 200,
                color: 'red',
                createdAt: 1,
                updatedAt: 1,
              ),
          ];
          Future<void> oneByOne() async {
            for (final row in rows) {
              await db.into(db.categories).insert(row);
            }
          }

          final result = await run(
            () => switch (way) {
              'one by one' => oneByOne(),
              'in a transaction' => db.transaction(oneByOne),
              _ => db.transaction(
                () => db.batch((b) => b.insertAll(db.categories, rows)),
              ),
            },
          );
          expect(result, isA<StorageFull>());
          // The database still works, and nothing was half saved.
          final names = await db.select(db.categories).get();
          expect(names, way == 'one by one' ? isNotEmpty : hasLength(19));
        });
      }

      test('any other database error', () async {
        final result = await run(
          () => db.customUpdate("UPDATE app_settings SET theme = 'pink'"),
        );
        expect(result, isA<StorageFailed>());
      });

      test('a mistake in the code is not hidden', () async {
        await expectLater(
          guard(() async => throw StateError('mistake')),
          throwsStateError,
        );
      });
    });
  }

  test('the log contains no private text', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    // `guard` logs with dart:developer, which a test cannot read. So the
    // message is compared with what SQLite would have told.
    Object? error;
    try {
      await db.customUpdate(
        "INSERT INTO accounts VALUES ('x', ' private name', 'cash', 'INR', 0, "
        'NULL, 1, 1)',
      );
    } on Exception catch (e) {
      error = e;
    }
    expect('$error', contains('private name'));
    expect(
      File('lib/core/database/guard.dart').readAsStringSync(),
      contains(r"log('Database error $code', stackTrace: stack)"),
    );
  });
}
