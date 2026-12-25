import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/constants/built_in_categories.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/open_database.dart';

import '../../support/database.dart';

void main() {
  late Directory folder;
  late File file;
  setUp(() {
    folder = Directory.systemTemp.createTempSync('spendwise');
    file = File('${folder.path}/new folder/spendwise.sqlite');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<int> countCategories(AppDatabase db) async =>
      (await db.select(db.categories).get()).length;

  test('a new user gets one account and the categories', () async {
    final db = memoryDatabase();
    addTearDown(db.close);

    final account = await db.select(db.accounts).getSingle();
    expect(account.name, 'Cash');
    expect(account.type, 'cash');
    expect(account.currencyCode, 'INR');
    expect(account.openingBalanceMinor, 0);

    final categories = await db.select(db.categories).get();
    List<String> names(String kind) => [
      for (final c in categories)
        if (c.kind == kind) c.name,
    ];
    expect(names('expense'), [
      'Food',
      'Groceries',
      'Transport',
      'Rent',
      'Bills',
      'Shopping',
      'Health',
      'Education',
      'Entertainment',
      'Travel',
      'Family',
      'Other',
      'Balance correction',
    ]);
    expect(names('income'), [
      'Salary',
      'Business',
      'Interest',
      'Gifts',
      'Other',
      'Balance correction',
    ]);
    expect(
      {
        for (final c in categories)
          if (c.name == 'Balance correction') c.kind: c.id,
      },
      {'expense': correctionExpenseId, 'income': correctionIncomeId},
    );
    // In a chart, two categories next to each other need two colours.
    final expenses = categories.where((c) => c.kind == 'expense').take(12);
    expect({for (final c in expenses) c.color}, hasLength(12));

    final settings = await db.select(db.appSettings).getSingle();
    expect(settings.theme, 'system');
    expect((settings.monthStartDay, settings.weekStartDay), (1, 1));
  });

  test('the second start adds nothing', () async {
    for (var start = 1; start <= 2; start++) {
      final db = AppDatabase(openFile(file));
      expect(await countCategories(db), 19, reason: 'start $start');
      await db.close();
    }
  });

  test(
    'a first start that is cut off anywhere is repeated completely',
    () async {
      // Only the first changes reach the file: none, one, two, and so on, until
      // a start gets through. That is what a phone leaves that stops the app.
      var finished = false;
      for (var changes = 0; !finished; changes++) {
        final cutOff = File('${folder.path}/$changes.sqlite');
        var left = changes;
        final db = AppDatabase(
          NativeDatabase(
            cutOff,
            setup: (raw) => raw.commitFilter = () => left-- > 0,
          ),
        );
        try {
          await countCategories(db);
          finished = true;
        } on Exception {
          // The start was cut off.
        }
        await db.close();
        if (changes == 0) {
          expect(finished, isFalse, reason: 'nothing was cut off');
        }

        final next = AppDatabase(NativeDatabase(cutOff));
        final categories = await countCategories(next);
        expect(categories, 19, reason: 'cut off after $changes changes');
        expect(await next.select(next.appSettings).get(), hasLength(1));
        expect(await next.select(next.accounts).get(), hasLength(1));
        await next.close();
      }
    },
  );

  test(
    'a file from a newer app version is refused and stays as it is',
    () async {
      final db = AppDatabase(openFile(file));
      await countCategories(db);
      await db.customStatement('PRAGMA user_version = 99');
      await db.close();
      final before = file.readAsBytesSync();

      final older = AppDatabase(openFile(file));
      await expectLater(countCategories(older), throwsA(anything));
      await older.close();
      expect(file.readAsBytesSync(), before);
    },
  );

  test('a damaged file is refused and stays as it is', () async {
    file.parent.createSync();
    file.writeAsStringSync('This is not a database. ' * 200);
    final before = file.readAsBytesSync();

    final db = AppDatabase(openFile(file));
    await expectLater(countCategories(db), throwsA(anything));
    await db.close();
    expect(file.readAsBytesSync(), before);
  });

  test('every connection has the settings from the design', () async {
    Future<Object?> read(AppDatabase db, String name) async =>
        (await db.customSelect('PRAGMA $name').getSingle()).data.values.single;

    for (var start = 1; start <= 2; start++) {
      final db = AppDatabase(openFile(file));
      expect(await read(db, 'foreign_keys'), 1);
      expect(await read(db, 'journal_mode'), 'wal');
      expect(await read(db, 'synchronous'), 2, reason: '2 means FULL');
      expect(await read(db, 'busy_timeout'), 5000);
      expect(await read(db, 'user_version'), 1);
      await db.close();
    }
  });

  test(
    'a file from a newer version of the app is refused, not changed',
    () async {
      file.parent.createSync(recursive: true);
      final old = AppDatabase(NativeDatabase(file));
      await old.customStatement('PRAGMA user_version = 99');
      await old.close();
      final before = file.readAsBytesSync();

      final db = AppDatabase(NativeDatabase(file));
      await expectLater(countCategories(db), throwsException);
      await db.close();
      expect(file.readAsBytesSync(), before);
    },
  );
}
