import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/categories/data/category_mapper.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/used_by.dart';
import 'package:spendwise/shared/models/year_month.dart';

final class const DriftCategoryRepository(
  final AppDatabase _db,
  final Clock _now,
) implements CategoryRepository {
  SimpleSelectStatement<Categories, CategoryRow> get _all =>
      _db.select(_db.categories)..orderBy([
        (c) => OrderingTerm(expression: c.name.collate(Collate.noCase)),
        (c) => OrderingTerm(expression: c.createdAt),
      ]);

  @override
  Stream<List<Category>> watchAll() =>
      _all.map((row) => row.toEntity()).watch();

  @override
  Future<List<Category>> all() => _all.map((row) => row.toEntity()).get();

  @override
  Future<bool> isUsed(String id) => _db.categoryIsUsed(id).getSingle();

  @override
  Future<List<UsedBy>> usedBy(String id) async {
    final settings = await _db.select(_db.appSettings).getSingle();
    final month = YearMonth.containing(
      CalendarDate.of(_now()),
      startDay: settings.monthStartDay,
    );
    return await _db
        .categoryUsers(id, month.iso)
        .map((row) => (kind: UserKind.values.byName(row.kind), name: row.name))
        .get();
  }

  @override
  Future<Result<void>> save(Category category) => guard(
    () =>
        _db.into(_db.categories).insertOnConflictUpdate(category.toRow(_now())),
  );

  @override
  Future<Result<void>> delete(String id) => guard(
    () => (_db.delete(_db.categories)..where((c) => c.id.equals(id))).go(),
  );
}
