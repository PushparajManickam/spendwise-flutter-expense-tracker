import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';

/// All categories.
class CategoriesCubit(final CategoryRepository _repository)
    extends WatchCubit<List<Category>> {
  @override
  Stream<List<Category>> open() => _repository.watchAll();
}
