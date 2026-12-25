import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/recurring/domain/recurring_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

/// Creates the entries that are due. Safe to call as often as you like.
final class const CreateDueTransactions(
  final RecurringRepository _repository,
  final Clock _now,
) {
  /// More than this at once is probably a wrong clock, so the user is asked.
  static const maxWithoutAsking = 100;

  /// Gives back how many entries wait for a yes. Zero means that all of them
  /// exist now.
  Future<Result<int>> call({bool isConfirmed = false}) async {
    final today = CalendarDate.of(_now());
    final waiting = await _repository.countDue(today);
    if (waiting == 0) return const Ok(0);
    if (waiting > maxWithoutAsking && !isConfirmed) return Ok(waiting);
    return switch (await _repository.createDue(today)) {
      Ok() => const Ok(0),
      Err(:final failure) => Err(failure),
    };
  }
}
