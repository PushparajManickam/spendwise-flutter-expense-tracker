import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/domain/goal_repository.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';

/// All savings goals.
class GoalsCubit(final GoalRepository _repository)
    extends WatchCubit<List<GoalProgress>> {
  @override
  Stream<List<GoalProgress>> open() => _repository.watchAll();
}
