import 'package:flutter_test/flutter_test.dart';

import '../../support/entries.dart';

void main() {
  test('each stream follows its own tables, also beside another one', () async {
    final data = TestData();
    addTearDown(data.db.close);
    await data.fill();
    final db = data.db;
    final settings = db
        .watchTogether({db.appSettings}, () async => 0)
        .listen((_) {});
    addTearDown(settings.cancel);
    await pumpEventQueue();

    final names = <String>[];
    final accounts = db
        .watchTogether(
          {db.accounts},
          () async => [
            for (final one in await data.accounts.balances()) one.account.name,
          ].join(', '),
        )
        .listen(names.add);
    addTearDown(accounts.cancel);
    await pumpEventQueue();
    await db.customUpdate(
      "UPDATE accounts SET name = 'New name' WHERE id = 'wallet'",
      updates: {db.accounts},
    );
    await pumpEventQueue();

    expect(names, hasLength(2));
    expect(names.last, contains('New name'));
  });
}
