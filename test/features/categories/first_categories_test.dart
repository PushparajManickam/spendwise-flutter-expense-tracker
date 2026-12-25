import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/theme/category_colors.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_icon.dart';

import '../../support/entries.dart';

void main() {
  test('D3, D4: every category of the first start has a real look', () async {
    final data = TestData();
    addTearDown(data.db.close);
    for (final category in await data.categories.all()) {
      expect(categoryIcons, contains(category.icon), reason: category.name);
      expect(categoryColors, contains(category.color), reason: category.name);
    }
  });
}
