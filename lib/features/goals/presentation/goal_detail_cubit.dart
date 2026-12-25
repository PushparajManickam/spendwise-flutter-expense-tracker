import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/domain/goal_repository.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';

/// One goal and its contributions.
class GoalDetailCubit(final GoalRepository _repository, final String _id)
    extends WatchCubit<GoalDetail?> {
  @override
  Stream<GoalDetail?> open() => _repository.watchDetail(_id);

  /// Gives back what was deleted, for [restore].
  Future<Result<GoalContribution>> delete(String contributionId) =>
      _repository.deleteContribution(contributionId);

  Future<Result<void>> restore(GoalContribution contribution) =>
      _repository.saveContribution(contribution);
}
