import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/features/categories/domain/category.dart';

extension CategoryRowMapper on CategoryRow {
  Category toEntity() => Category(
    id: id,
    // The table accepts only the names of this enum.
    kind: CategoryKind.values.byName(kind),
    name: name,
    icon: icon,
    color: color,
    createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt, isUtc: true),
    archivedAt: switch (archivedAt) {
      final at? => DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
      null => null,
    },
  );
}

extension CategoryMapper on Category {
  CategoriesCompanion toRow(DateTime now) => CategoriesCompanion.insert(
    id: id,
    kind: kind.name,
    name: name,
    icon: icon,
    color: color,
    archivedAt: Value(archivedAt?.millisecondsSinceEpoch),
    createdAt: createdAt.millisecondsSinceEpoch,
    updatedAt: now.millisecondsSinceEpoch,
  );
}
