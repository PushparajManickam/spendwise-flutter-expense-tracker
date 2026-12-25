import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/features/backup/domain/csv.dart';
import 'package:spendwise/features/backup/domain/entry_exchange.dart';
import 'package:spendwise/features/backup/domain/entry_table.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/typed_text.dart';

import '../../support/entries.dart';

const _titles = 'date,type,amount,currency,account,to_account,category,note';

void main() {
  group('J2: a table', () {
    const strange = [
      'plain',
      'a,b',
      'say "hi"',
      'two\nlines',
      'two\r\nlines',
      '=1+1',
      '+91 98',
      '-5',
      '@home',
      "'quoted",
      "''twice",
      '\ttab',
      'चाय ₹20 😀',
      ' spaces ',
      "it's",
      "'",
    ];

    test('gives back every text exactly', () {
      final text = writeCsv([
        for (final field in strange) [field, 'x'],
      ]);
      expect([for (final row in readCsv(text)!) row.fields.first], strange);
    });

    test('has no field that a spreadsheet could run', () {
      for (final field in strange) {
        final written = writeCsv([
          [field],
        ]).substring(1);
        expect(written, isNot(matches(r'^"?[=+\-@\t\r]')));
      }
    });

    test('names the line on which a row begins', () {
      expect(
        [for (final row in readCsv('a\r\n"b\nb"\n\nc')!) row.line],
        [1, 2, 5],
      );
      expect(readCsv('a,"never closed'), isNull);
    });
  });

  group('J3: import', () {
    late TestData data;
    setUp(() async {
      data = TestData();
      await data.fill();
    });
    tearDown(() => data.db.close());

    Future<List<TransactionItem>> all() =>
        data.transactions.list(const TransactionFilter(), limit: 1000);

    Future<ImportPreview?> read(List<String> lines) async => readEntries(
      [_titles, ...lines].join('\n'),
      accounts: [for (final a in await data.accounts.balances()) a.account],
      categories: await data.categories.all(),
      existing: [for (final item in await all()) item.transaction],
      now: testNow(),
      newId: () => 'new ${count++}',
    );

    test('an export comes back as the same entries', () async {
      for (final e in [
        entry(id: 'a', note: '=Tea, "hot"\nand cold', paise: 5),
        entry(id: 'b', details: const Income('pay'), paise: 999999999999),
        entry(id: 'c', details: const Refund('books'), paise: 100),
        entry(id: 'd', details: const Transfer('bank')),
      ]) {
        await data.add(e);
      }
      final items = await all();
      final table = writeEntries(items);
      expect(table, contains('2026-07-20,expense,0.05,INR,Wallet,,Snacks,'));
      final preview = readEntries(
        table,
        accounts: [for (final a in await data.accounts.balances()) a.account],
        categories: await data.categories.all(),
        existing: const [],
        now: testNow(),
        newId: () => fail('nothing is new'),
      )!;
      expect(preview.wrong, isEmpty);
      Object facts(Transaction e) => (e.details, e.amount, e.date, e.note);
      expect(
        [
          for (final row in preview.rows)
            facts(entryOf(row.draft, id: '', createdAt: testNow())),
        ],
        [for (final item in items) facts(item.transaction)],
      );
    });

    test('every problem of a line is named', () async {
      final preview = (await read([
        '2026-02-30,gift,5,USD,Wallet,,Snacks,',
        '2026-07-01,expense,0,INR,Wallet,,Snacks,',
        '2026-07-01,expense,five,INR,,,,',
        '2026-07-29,expense,5,INR,Wallet,,Snacks,',
        '1999-12-31,transfer,5,INR,Wallet,wallet,,',
        'only,three,fields',
        '2026-07-01,expense,5,INR,${'x' * 41},,Snacks,',
        '2026-07-01,expense,5,INR,Wallet,,Snacks,fine',
      ]))!;
      expect(
        [for (final one in preview.wrong) one.problems],
        [
          {ImportProblem.date, ImportProblem.type, ImportProblem.currency},
          {TransactionProblem.amountZero},
          {
            AmountProblem.invalid,
            TransactionProblem.accountMissing,
            TransactionProblem.categoryMissing,
          },
          {TransactionProblem.dateInFuture},
          {TransactionProblem.sameAccount, TransactionProblem.dateTooOld},
          {ImportProblem.fields},
          {ImportProblem.accountName},
        ],
      );
      expect(preview.rows.single.line, 9);
    });

    test('duplicates are counted, not only found', () async {
      await data.add(entry(id: 'a', note: 'Tea', on: '2026-07-01'));
      const line = '2026-07-01,expense,250.00,INR,Wallet,,Snacks,Tea';
      final preview = (await read([line, line]))!;
      expect([for (final r in preview.rows) r.isDuplicate], [true, false]);
    });

    test('new names appear once, and not for a wrong line', () async {
      final preview = (await read([
        '2026-07-01,expense,5,INR,Purse,,Toys,',
        '2026-07-01,expense,5,INR,PURSE,,toys,',
        '2026-07-01,income,5,INR,Wallet,,Toys,',
        '2026-07-01,expense,0,INR,Ghost,,Nothing,',
      ]))!;
      expect([for (final a in preview.newAccounts) a.name], ['Purse']);
      expect([for (final c in preview.newCategories) c.name], ['Toys', 'Toys']);
      expect(
        chosenRows(preview, (withDuplicates: true, withNew: false)),
        isEmpty,
      );
    });

    test('something else is not a table', () async {
      for (final text in ['', 'hello', 'date,type\n1,2', '"open']) {
        expect(
          readEntries(
            text,
            accounts: const [],
            categories: const [],
            existing: const [],
            now: testNow(),
            newId: () => '',
          ),
          isNull,
          reason: text,
        );
      }
    });
  });
}

int count = 0;
