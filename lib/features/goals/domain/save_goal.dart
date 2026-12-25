import 'package:equatable/equatable.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/domain/goal_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';

enum GoalProblem { targetZero, dateInPast }

/// What the form holds.
final class const GoalDraft({
  final String name = '',
  final String targetText = '',
  final CalendarDate? targetDate,
  final String? accountId,
}) extends Equatable {
  GoalDraft copyWith({String? name, String? targetText}) => GoalDraft(
    name: name ?? this.name,
    targetText: targetText ?? this.targetText,
    targetDate: targetDate,
    accountId: accountId,
  );

  /// Null takes the date away.
  GoalDraft withDate(CalendarDate? date) => GoalDraft(
    name: name,
    targetText: targetText,
    targetDate: date,
    accountId: accountId,
  );

  /// Null takes the account away.
  GoalDraft withAccount(String? id) => GoalDraft(
    name: name,
    targetText: targetText,
    targetDate: targetDate,
    accountId: id,
  );

  @override
  List<Object?> get props => [name, targetText, targetDate, accountId];
}

final class const SaveGoal(
  final GoalRepository _repository,
  final Clock _now,
  final String Function() _newId,
) {
  /// All problems at once.
  Set<Enum> check(GoalDraft draft, {SavingsGoal? original}) {
    final (:money, :problem) = readAmount(draft.targetText);
    final date = draft.targetDate;
    return {
      ?checkName(draft.name.trim()),
      ?problem,
      if (money == Money.zero) GoalProblem.targetZero,
      // A date that has passed meanwhile may stay.
      if (date != null &&
          date < CalendarDate.of(_now()) &&
          date != original?.targetDate)
        GoalProblem.dateInPast,
    };
  }

  /// [original] is the stored version when a goal is edited.
  Future<Result<void>> call(GoalDraft draft, {SavingsGoal? original}) async {
    final problems = check(draft, original: original);
    if (problems.isNotEmpty) return Err(InvalidInput(problems));
    return await _repository.save(
      SavingsGoal(
        id: original?.id ?? _newId(),
        name: draft.name.trim(),
        target: readAmount(draft.targetText).money!,
        targetDate: draft.targetDate,
        accountId: draft.accountId,
        createdAt: original?.createdAt ?? _now(),
        archivedAt: original?.archivedAt,
      ),
    );
  }
}
