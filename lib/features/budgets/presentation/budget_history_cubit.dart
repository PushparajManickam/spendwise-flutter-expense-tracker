import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/domain/budget_repository.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';

/// The last 12 months of one budget.
class BudgetHistoryCubit(final BudgetRepository _repository, final String _id)
    extends WatchCubit<BudgetHistory?> {
  @override
  Stream<BudgetHistory?> open() => _repository.watchHistory(_id);
}
