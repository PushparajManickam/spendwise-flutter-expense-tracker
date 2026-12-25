import 'package:equatable/equatable.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/percent.dart';

/// An amount to save up. Whether it is reached follows from the
/// contributions, so that is not stored.
final class const SavingsGoal({
  required final String id,
  required final String name,
  required final Money target,
  required final DateTime createdAt,
  final CalendarDate? targetDate,

  /// Where the money is collected. Without one, a contribution is only noted.
  final String? accountId,
  final DateTime? archivedAt,
}) extends Equatable {
  bool get isArchived => archivedAt != null;

  SavingsGoal withArchivedAt(DateTime? archivedAt) => SavingsGoal(
    id: id,
    name: name,
    target: target,
    createdAt: createdAt,
    targetDate: targetDate,
    accountId: accountId,
    archivedAt: archivedAt,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    target,
    createdAt,
    targetDate,
    accountId,
    archivedAt,
  ];
}

/// A goal with what has been saved for it.
final class const GoalProgress({
  required final SavingsGoal goal,
  required final Money saved,
}) extends Equatable {
  bool get isCompleted => goal.target.compareTo(saved) <= 0;

  /// Never below zero.
  Money get remaining => isCompleted ? Money.zero : goal.target - saved;

  int get percent => percentOf(saved.paise, goal.target.paise)!;

  @override
  List<Object?> get props => [goal, saved];
}

/// Money set aside for a goal without an account. It changes no balance.
final class const GoalContribution({
  required final String id,
  required final String goalId,
  required final Money amount,
  required final CalendarDate date,
  required final DateTime createdAt,
}) extends Equatable {
  @override
  List<Object?> get props => [id, goalId, amount, date, createdAt];
}

/// One line in the history of a goal: a contribution, or a transfer into its
/// account.
typedef GoalMovement = ({
  String id,
  CalendarDate date,
  Money amount,
  bool isTransfer,
});

typedef GoalDetail = ({
  GoalProgress progress,

  /// Newest first.
  List<GoalMovement> movements,
});
