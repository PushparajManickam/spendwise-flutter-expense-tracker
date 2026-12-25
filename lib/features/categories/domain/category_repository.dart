import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/shared/models/used_by.dart';

abstract interface class CategoryRepository {
  /// All categories sorted by name, archived ones too, and again after every
  /// change.
  Stream<List<Category>> watchAll();

  /// The same, once.
  Future<List<Category>> all();

  /// Whether an entry uses it. Then it can only be archived.
  Future<bool> isUsed(String id);

  /// What still needs it. As long as there is something, it stays active.
  Future<List<UsedBy>> usedBy(String id);

  /// Adds it, or replaces the one with the same id.
  Future<Result<void>> save(Category category);

  Future<Result<void>> delete(String id);
}
