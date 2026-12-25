import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';

/// Hides a category from forms, or brings it back. It refuses while something
/// still needs it: a recurring transaction, for example, goes on creating
/// entries.
final class const ArchiveCategory(
  final CategoryRepository _repository,
  final Clock _now,
) {
  Future<Result<void>> call(Category category) async {
    if (category.isArchived) {
      return await _repository.save(category.withArchivedAt(null));
    }
    if ((await _repository.usedBy(category.id)).isNotEmpty) {
      return const Err(StillInUse());
    }
    return await _repository.save(category.withArchivedAt(_now()));
  }
}
