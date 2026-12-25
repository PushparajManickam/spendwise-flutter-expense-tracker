import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/database/app_database.dart';

import '../../support/database.dart';

/// The tables refuse a wrong row even when the code above them has a mistake.
/// Every case names the reason too. A row that is refused by accident, for
/// example because of a typing mistake in this file, would prove nothing.
void main() {
  late AppDatabase db;
  setUp(() async {
    db = memoryDatabase();
    for (final sql in [
      _account('wallet', 'Wallet'),
      _account('bank', 'Bank'),
      _category('pay', 'income', 'Pay'),
      _category('snacks', 'expense', 'Snacks'),
      _entry('used'),
      _photo('used', 0, '1.jpg'),
    ]) {
      await db.customStatement(sql);
    }
  });
  tearDown(() => db.close());

  const amountRange = 'amount_minor BETWEEN 1 AND 999999999999';
  const realDate = 'occurred_on IS date(occurred_on)';
  const nameLength = 'name = trim(name) AND length(name) BETWEEN 1 AND 40';
  const reference = 'FOREIGN KEY constraint failed';

  final refused = <String, (String, String)>{
    'W1: amount zero': (_entry('x', amount: 0), amountRange),
    'W1: amount below zero': (_entry('x', amount: -1), amountRange),
    'W1: amount above the limit': (
      _entry('x', amount: 1000000000000),
      amountRange,
    ),
    'W1: part of a paisa': (
      _entry('x', amount: 12.5),
      'cannot store REAL value in INTEGER column',
    ),
    'W1: amount as text': (
      _entry('x', amount: "'abc'"),
      'cannot store TEXT value in INTEGER column',
    ),
    'W5: day that does not exist': (_entry('x', on: '2026-02-30'), realDate),
    'W5: day in another format': (_entry('x', on: '24/12/2026'), realDate),
    'W5: day with a time': (_entry('x', on: '2026-12-24 10:00'), realDate),
    'W5: day before 2000': (_entry('x', on: '1999-12-31'), realDate),
    'unknown type': (_entry('x', type: 'gift'), 'type IN'),
    'expense without a category': (
      _entry('x', category: null),
      '(category_id IS NULL)',
    ),
    'expense in an income category': (_entry('x', category: 'pay'), reference),
    'income in an expense category': (_entry('x', type: 'income'), reference),
    'refund in an income category': (
      _entry('x', type: 'refund', category: 'pay'),
      reference,
    ),
    'category that does not exist': (_entry('x', category: 'no'), reference),
    'account that does not exist': (_entry('x', account: 'no'), reference),
    'expense with a second account': (
      _entry('x', to: 'bank'),
      '(to_account_id IS NOT NULL)',
    ),
    'transfer without a second account': (
      _entry('x', type: 'transfer', category: null),
      '(to_account_id IS NOT NULL)',
    ),
    'transfer to the same account': (
      _entry('x', type: 'transfer', category: null, to: 'wallet'),
      'to_account_id IS NOT account_id',
    ),
    'transfer with a category': (
      _entry('x', type: 'transfer', to: 'bank'),
      '(category_id IS NULL)',
    ),
    'note of 501 letters': (_entry('x', note: 'n' * 501), 'length(note)'),
    'two accounts with one name, in other letters': (
      _account('x', 'WALLET'),
      'UNIQUE constraint failed: accounts.name',
    ),
    'account name with a space at the start': (
      _account('x', ' New'),
      nameLength,
    ),
    'account without a name': (_account('x', ''), nameLength),
    'account name of 41 letters': (_account('x', 'a' * 41), nameLength),
    'unknown account type': (_account('x', 'New', type: 'gold'), 'type IN'),
    'currency in small letters': (
      _account('x', 'New', currency: 'inr'),
      'currency_code GLOB',
    ),
    'two categories of one kind with one name': (
      _category('x', 'expense', 'snacks'),
      'UNIQUE constraint failed: categories.kind, categories.name',
    ),
    'another kind for a category in use': (
      "UPDATE categories SET kind = 'income' WHERE id = 'snacks'",
      reference,
    ),
    'deleting an account in use': (
      "DELETE FROM accounts WHERE id = 'wallet'",
      reference,
    ),
    'deleting a category in use': (
      "DELETE FROM categories WHERE id = 'snacks'",
      reference,
    ),
    'photo name with a folder': (_photo('used', 1, '../a.jpg'), 'NOT GLOB'),
    'photo name with a Windows folder': (
      _photo('used', 1, r'a\b.jpg'),
      'NOT GLOB',
    ),
    'sixth photo': (_photo('used', 5, 'f.jpg'), 'position BETWEEN 0 AND 4'),
    'photo without an entry': (_photo('no', 0, 'f.jpg'), reference),
    'S3: unknown theme': ("UPDATE app_settings SET theme = 'pink'", 'theme IN'),
    'S1: month that starts on day 29': (
      'UPDATE app_settings SET month_start_day = 29',
      'month_start_day BETWEEN 1 AND 28',
    ),
    'S2: weekday 8': (
      'UPDATE app_settings SET week_start_day = 8',
      'week_start_day BETWEEN 1 AND 7',
    ),
    'second row of settings': (
      'INSERT INTO app_settings (id, updated_at) VALUES (2, 1)',
      'id = 1',
    ),
  };
  for (final MapEntry(key: name, value: (sql, reason)) in refused.entries) {
    test('refuses: $name', () async {
      await expectLater(
        db.customStatement(sql),
        throwsA(
          isA<SqliteException>().having(
            (error) => error.message,
            'reason',
            contains(reason),
          ),
        ),
      );
    });
  }

  final accepted = <String, String>{
    'W1: the smallest amount': _entry('x', amount: 1),
    'W1: the largest amount': _entry('x', amount: 999999999999),
    'W5: the first day': _entry('x', on: '2000-01-01'),
    'W5: a leap day': _entry('x', on: '2028-02-29'),
    'income': _entry('x', type: 'income', category: 'pay'),
    'refund': _entry('x', type: 'refund'),
    'transfer': _entry('x', type: 'transfer', category: null, to: 'bank'),
    'note of 500 letters': _entry('x', note: 'n' * 500),
    'one name for income and for expenses': _category('x', 'income', 'Snacks'),
    'fifth photo': _photo('used', 4, 'f.jpg'),
    'S1: month that starts on day 28':
        'UPDATE app_settings SET month_start_day = 28',
  };
  for (final MapEntry(key: name, value: sql) in accepted.entries) {
    test('accepts: $name', () => db.customStatement(sql));
  }

  test('the name of an archived account can be used again', () async {
    await db.customStatement(
      "UPDATE accounts SET archived_at = 1 WHERE id = 'bank'",
    );
    await db.customStatement(_account('bank2', 'bank'));
    await expectLater(
      db.customStatement(
        "UPDATE accounts SET archived_at = NULL WHERE id = 'bank'",
      ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('photos go with their entry', () async {
    await db.customStatement("DELETE FROM transactions WHERE id = 'used'");
    expect(await db.select(db.transactionPhotos).get(), isEmpty);
  });
}

String _account(
  String id,
  String name, {
  String type = 'cash',
  String currency = 'INR',
}) =>
    "INSERT INTO accounts VALUES ('$id', '$name', '$type', '$currency', 0, "
    'NULL, 1, 1)';

String _category(String id, String kind, String name) =>
    "INSERT INTO categories VALUES ('$id', '$kind', '$name', 'icon', 'red', "
    'NULL, 1, 1)';

String _photo(String entry, int position, String file) =>
    "INSERT INTO transaction_photos VALUES ('$entry', $position, '$file')";

String _entry(
  String id, {
  String type = 'expense',
  Object amount = 100,
  String on = '2026-12-24',
  String account = 'wallet',
  String? to,
  String? category = 'snacks',
  String note = '',
}) {
  String text(String? value) => value == null ? 'NULL' : "'$value'";
  return 'INSERT INTO transactions (id, type, amount_minor, occurred_on, '
      'account_id, to_account_id, category_id, note, created_at, updated_at) '
      "VALUES ('$id', '$type', $amount, '$on', '$account', ${text(to)}, "
      "${text(category)}, '$note', 1, 1)";
}
