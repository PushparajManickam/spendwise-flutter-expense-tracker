import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/domain/budget_repository.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';

/// The budgets of the current month.
class BudgetsCubit(final BudgetRepository _repository)
    extends WatchCubit<BudgetMonth> {
  @override
  Stream<BudgetMonth> open() => _repository.watchCurrent();
}
