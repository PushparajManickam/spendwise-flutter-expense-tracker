import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/domain/goal_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';

final class const DriftGoalRepository(final AppDatabase _db, final Clock _now)
    implements GoalRepository {
  Selectable<GoalProgress> get _all => _db.goalProgress().map(
    (row) => GoalProgress(goal: _toEntity(row.g), saved: Money(row.savedMinor)),
  );

  @override
  Stream<List<GoalProgress>> watchAll() => _all.watch();

  @override
  Stream<GoalDetail?> watchDetail(String id) => _db.watchTogether({
    _db.savingsGoals,
    _db.goalContributions,
    _db.transactions,
  }, () => detail(id));

  @override
  Future<GoalDetail?> detail(String id) => _db.transaction(() async {
    final progress = (await _all.get())
        .where((one) => one.goal.id == id)
        .firstOrNull;
    if (progress == null) return null;
    return (
      progress: progress,
      movements: await _db
          .goalHistory(id)
          .map(
            (row) => (
              id: row.id,
              date: CalendarDate.parse(row.contributedOn),
              amount: Money(row.amountMinor),
              isTransfer: row.isTransfer == 1,
            ),
          )
          .get(),
    );
  });

  @override
  Future<Result<void>> save(SavingsGoal goal) => guard(
    () => _db
        .into(_db.savingsGoals)
        .insertOnConflictUpdate(
          SavingsGoalsCompanion.insert(
            id: goal.id,
            name: goal.name,
            targetMinor: goal.target.paise,
            targetOn: Value(goal.targetDate?.iso),
            accountId: Value(goal.accountId),
            archivedAt: Value(goal.archivedAt?.millisecondsSinceEpoch),
            createdAt: goal.createdAt.millisecondsSinceEpoch,
            updatedAt: _now().millisecondsSinceEpoch,
          ),
        ),
  );

  @override
  Future<Result<void>> delete(String id) => guard(
    () => (_db.delete(_db.savingsGoals)..where((g) => g.id.equals(id))).go(),
  );

  @override
  Future<Result<void>> saveContribution(GoalContribution contribution) => guard(
    () => _db
        .into(_db.goalContributions)
        .insertOnConflictUpdate(
          GoalContributionsCompanion.insert(
            id: contribution.id,
            goalId: contribution.goalId,
            amountMinor: contribution.amount.paise,
            contributedOn: contribution.date.iso,
            createdAt: contribution.createdAt.millisecondsSinceEpoch,
            updatedAt: _now().millisecondsSinceEpoch,
          ),
        ),
  );

  @override
  Future<Result<GoalContribution>> deleteContribution(String id) => guard(
    () => _db.transaction(() async {
      final row = await (_db.select(
        _db.goalContributions,
      )..where((c) => c.id.equals(id))).getSingleOrNull();
      if (row == null) throw const FormatException('already deleted');
      await (_db.delete(
        _db.goalContributions,
      )..where((c) => c.id.equals(id))).go();
      return GoalContribution(
        id: row.id,
        goalId: row.goalId,
        amount: Money(row.amountMinor),
        date: CalendarDate.parse(row.contributedOn),
        createdAt: _time(row.createdAt),
      );
    }),
  );
}

SavingsGoal _toEntity(SavingsGoalRow row) => SavingsGoal(
  id: row.id,
  name: row.name,
  target: Money(row.targetMinor),
  targetDate: row.targetOn == null ? null : CalendarDate.parse(row.targetOn!),
  accountId: row.accountId,
  createdAt: _time(row.createdAt),
  archivedAt: row.archivedAt == null ? null : _time(row.archivedAt!),
);

DateTime _time(int millis) =>
    DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
