import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/domain/goal_repository.dart';
import 'package:spendwise/features/goals/domain/save_goal.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

/// Adds or edits a savings goal. Without an id it is a new one.
class GoalFormCubit(
  final GoalRepository _repository,
  final SaveGoal _save,
  final Clock _now,
  final String? _id,
) extends DraftCubit<GoalDraft> {
  GoalDetail? _original;

  bool get isNew => _id == null;
  bool get isArchived => _original?.progress.goal.isArchived ?? false;

  CalendarDate get today => CalendarDate.of(_now());

  /// Contributions that go with the goal, because they are not transfers.
  int get lostContributions =>
      _original!.movements.where((one) => !one.isTransfer).length;

  @override
  Future<GoalDraft?> load() async {
    final id = _id;
    if (id == null) return const GoalDraft();
    final original = _original = await _repository.detail(id);
    if (original == null) return null;
    final goal = original.progress.goal;
    return GoalDraft(
      name: goal.name,
      targetText: goal.target.asInput,
      targetDate: goal.targetDate,
      accountId: goal.accountId,
    );
  }

  @override
  Set<Enum> check(GoalDraft draft) =>
      _save.check(draft, original: _original?.progress.goal);

  @override
  Future<Result<void>> save(GoalDraft draft) =>
      _save(draft, original: _original?.progress.goal);

  /// Hides the goal among the archived ones, or brings it back.
  Future<void> toggleArchived() => run(
    () => _repository.save(
      _original!.progress.goal.withArchivedAt(isArchived ? null : _now()),
    ),
  );

  Future<void> delete() =>
      run(() => _repository.delete(_id!), done: DraftStatus.deleted);
}
