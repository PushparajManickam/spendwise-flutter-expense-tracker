import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/save_category.dart';

import '../../support/entries.dart';

void main() {
  late TestData data;
  late SaveCategory save;
  setUp(() async {
    data = TestData();
    await data.fill();
    save = SaveCategory(data.categories, testNow, () => 'new');
  });
  tearDown(() => data.db.close());

  const draft = CategoryDraft(
    kind: CategoryKind.expense,
    icon: 'food',
    color: 'green',
    name: 'Tea',
  );
  Matcher failsWith<T extends Failure>() =>
      isA<Err<void>>().having((e) => e.failure, 'failure', isA<T>());
  Future<Category> read(String id) async =>
      (await data.categories.all()).firstWhere((c) => c.id == id);

  test('D2: a new category is stored', () async {
    ok(await save(draft));
    final stored = await read('new');
    expect(stored.look, (name: 'Tea', icon: 'food', color: 'green'));
    expect(stored.kind, CategoryKind.expense);
  });

  test('D1: an edit cannot move a category to the other list', () async {
    ok(await save(draft, original: await read('pay')));
    expect((await read('pay')).kind, CategoryKind.income);
  });

  test('D1: the same name is allowed once in each list', () async {
    ok(await save(draft.copyWith(name: 'pay')));
    expect(
      await save(draft.copyWith(name: 'SNACKS')),
      failsWith<AlreadyExists>(),
    );
  });

  test('D2: a used category cannot be deleted, an unused one can', () async {
    await data.add(entry());
    expect(await data.categories.isUsed('snacks'), isTrue);
    expect(await data.categories.delete('snacks'), failsWith<StillInUse>());
    ok(await data.categories.delete('books'));
  });

  test('the categories of the app cannot be changed', () async {
    for (final category in await data.categories.all()) {
      if (!category.isBuiltIn) continue;
      expect(await save(draft, original: category), failsWith<StillInUse>());
    }
  });

  test('W6: a name is required, with at most 40 characters', () async {
    expect(await save(draft.copyWith(name: ' ')), failsWith<InvalidInput>());
    expect(
      await save(draft.copyWith(name: 'x' * 41)),
      failsWith<InvalidInput>(),
    );
    ok(await save(draft.copyWith(name: '🙂' * 40)));
  });
}
