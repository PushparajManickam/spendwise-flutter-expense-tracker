import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';

import '../../support/entries.dart';

void main() {
  late TestData data;
  setUp(() async {
    data = TestData();
    await data.fill();
  });
  tearDown(() => data.db.close());

  Future<List<String>> find(TransactionFilter filter, {int limit = 50}) async =>
      [
        for (final item in await data.transactions.list(filter, limit: limit))
          item.transaction.id,
      ];

  group('balances', () {
    test('B1: income, expense and refund change one balance', () async {
      await data.add(entry());
      await data.add(entry(details: const Refund('snacks'), paise: 5000));
      expect((await data.balances())['wallet'], 80000);
      await data.add(entry(details: const Income('pay'), paise: 1));
      expect((await data.balances())['wallet'], 80001);
    });

    test('B8: a transfer moves money and changes no total', () async {
      await data.add(entry(details: const Transfer('card'), paise: 5000));
      expect(await data.balances(), {'wallet': 95000, 'bank': 0, 'card': 0});
    });

    test(
      'B2: after an edit, balances are as if it had always been so',
      () async {
        await data.add(entry(id: 'x'));
        await data.add(
          entry(id: 'x', details: const Transfer('bank'), paise: 100),
        );
        expect(await data.balances(), {
          'wallet': 99900,
          'bank': 100,
          'card': -5000,
        });
      },
    );

    test('C3: 2,000 random steps agree with a second calculation', () async {
      final random = Random(7);
      final list = <String, Transaction>{};
      final deleted = <Transaction>[];
      const accounts = ['wallet', 'bank', 'card'];
      for (var step = 0; step < 2000; step++) {
        final from = accounts[random.nextInt(3)];
        final to =
            accounts[(accounts.indexOf(from) + 1 + random.nextInt(2)) % 3];
        final change = entry(
          id: '${random.nextInt(40)}',
          account: from,
          paise: 1 + random.nextInt(100000),
          details: [
            const Expense('snacks'),
            const Income('pay'),
            const Refund('books'),
            Transfer(to),
          ][random.nextInt(4)],
        );
        switch (random.nextInt(4)) {
          case 0 when list.containsKey(change.id):
            deleted.add(ok(await data.transactions.delete(change.id)));
            list.remove(change.id);
          case 1 when deleted.isNotEmpty:
            final undone = deleted.removeLast();
            if (list.containsKey(undone.id)) continue;
            await data.add(undone);
            list[undone.id] = undone;
          default:
            await data.add(change);
            list[change.id] = change;
        }
        if (step % 50 != 49) continue;
        final expected = {'wallet': 100000, 'bank': 0, 'card': -5000};
        for (final e in list.values) {
          final sign = e.details is Income || e.details is Refund ? 1 : -1;
          expected[e.accountId] =
              expected[e.accountId]! + sign * e.amount.paise;
          if (e.details case Transfer(:final toAccountId)) {
            expected[toAccountId] = expected[toAccountId]! + e.amount.paise;
          }
        }
        expect(await data.balances(), expected, reason: 'after step $step');
      }
    });
  });

  group('delete and undo', () {
    test(
      'B3: undo brings back the same entry, its photos and its place',
      () async {
        final middle = entry(id: 'b', photos: ['2.jpg', '1.jpg'], at: 2);
        await data.add(entry(id: 'a', at: 1));
        await data.add(middle);
        await data.add(entry(id: 'c', at: 3));
        final before = await find(const TransactionFilter());

        final deleted = ok(await data.transactions.delete('b'));
        expect(deleted, middle);
        expect(await find(const TransactionFilter()), ['c', 'a']);
        expect(await data.transactions.photoNames(), isEmpty);

        await data.add(deleted);
        expect(await find(const TransactionFilter()), before);
        expect(await data.transactions.find('b'), middle);
        expect(await data.transactions.photoNames(), {'1.jpg', '2.jpg'});
      },
    );

    test('what does not exist is found as nothing', () async {
      expect(await data.transactions.find('nowhere'), isNull);
    });
  });

  group('search and filter', () {
    setUp(() async {
      for (final e in [
        entry(id: 'tea', note: 'Masala TEA 100%', on: '2026-07-01'),
        entry(id: 'novel', details: const Expense('books'), on: '2026-07-31'),
        entry(id: 'move', details: const Transfer('bank'), on: '2026-06-30'),
        entry(id: 'wage', details: const Income('pay'), account: 'bank'),
      ]) {
        await data.add(e);
      }
    });

    for (final (text, found) in [
      ('tea', ['tea']),
      ('  Tea ', ['tea']),
      ('BOOK', ['novel']),
      ('bank', ['wage', 'move']),
      ('%', ['tea']),
      ('_', <String>[]),
      ("'", <String>[]),
    ]) {
      test('B4: "$text" finds $found', () async {
        expect(await find(TransactionFilter(text: text)), found);
      });
    }

    test('B4: letters outside A to Z are found as they are written', () async {
      await data.add(entry(id: 'cafe', note: 'CAFÉ किराना'));
      expect(await find(const TransactionFilter(text: 'café')), isEmpty);
      expect(await find(const TransactionFilter(text: 'cafÉ')), ['cafe']);
      expect(await find(const TransactionFilter(text: 'किराना')), ['cafe']);
    });

    test('B5: an account finds both sides of a transfer', () async {
      expect(await find(const TransactionFilter(accountId: 'bank')), [
        'wage',
        'move',
      ]);
    });

    test('B5: the last day of the dates does not count', () async {
      final july = (
        from: CalendarDate(2026, 7, 1),
        until: CalendarDate(2026, 7, 31),
      );
      expect(await find(TransactionFilter(dates: july)), ['wage', 'tea']);
    });

    test('B5: all parts apply together', () async {
      expect(
        await find(
          const TransactionFilter(
            text: 'wallet',
            accountId: 'wallet',
            categoryId: 'books',
          ),
        ),
        ['novel'],
      );
    });

    test('the limit keeps the newest', () async {
      expect(await find(const TransactionFilter(), limit: 1), ['novel']);
    });
  });

  test('C5: the history shows the balance after each entry', () async {
    await data.add(entry(id: 'a', paise: 1000, on: '2026-07-02', at: 9));
    await data.add(
      entry(id: 'b', details: const Transfer('bank'), paise: 2000, at: 1),
    );
    await data.add(
      entry(
        id: 'c',
        details: const Transfer('wallet'),
        account: 'bank',
        paise: 500,
        at: 2,
      ),
    );
    Future<List<(String, int, int)>> history(
      String account,
      int limit,
    ) async => [
      for (final h
          in await data.transactions.watchHistory(account, limit: limit).first)
        (h.item.transaction.id, h.change.paise, h.balanceAfter.paise),
    ];
    expect(await history('wallet', 50), [
      ('c', 500, 97500),
      ('b', -2000, 97000),
      ('a', -1000, 99000),
    ]);
    expect(await history('wallet', 1), [('c', 500, 97500)]);
    expect(await history('bank', 50), [('c', -500, 1500), ('b', 2000, 2000)]);
  });

  test('A7: the account used last is the one of the newest entry', () async {
    expect(await data.transactions.lastUsedAccountId(), isNull);
    await data.add(entry(account: 'bank', at: 5, on: '2026-07-01'));
    await data.add(entry(at: 4));
    expect(await data.transactions.lastUsedAccountId(), 'bank');
    final bank = (await data.accounts.balances())
        .firstWhere((b) => b.account.id == 'bank')
        .account;
    ok(await data.accounts.save(bank.withArchivedAt(testNow())));
    expect(await data.transactions.lastUsedAccountId(), 'wallet');
  });

  test('a list is sent once for each change', () async {
    final sizes = <int>[];
    final sub = data.transactions
        .watch(const TransactionFilter(), limit: 50)
        .listen((items) => sizes.add(items.length));
    addTearDown(sub.cancel);
    await pumpEventQueue();
    await data.add(entry(photos: ['a.jpg', 'b.jpg']));
    await pumpEventQueue();
    expect(sizes, [0, 1]);
  });

  test('the largest amount is stored', () async {
    await data.add(entry(id: 'max', paise: Money.max.paise));
    expect((await data.transactions.find('max'))!.amount, Money.max);
  });
}
