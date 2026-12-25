import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/goals/domain/goal.dart';

abstract interface class GoalRepository {
  /// All goals sorted by name, archived ones too, and again after every
  /// change.
  Stream<List<GoalProgress>> watchAll();

  /// One goal with all its contributions. Null when it does not exist (any
  /// more).
  Stream<GoalDetail?> watchDetail(String id);

  /// The same, once.
  Future<GoalDetail?> detail(String id);

  /// Adds it, or replaces the one with the same id.
  Future<Result<void>> save(SavingsGoal goal);

  /// Its transfers stay as normal transfers. Its other contributions go.
  Future<Result<void>> delete(String id);

  Future<Result<void>> saveContribution(GoalContribution contribution);

  /// Gives back what was deleted. Saving that again is the undo.
  Future<Result<GoalContribution>> deleteContribution(String id);
}
