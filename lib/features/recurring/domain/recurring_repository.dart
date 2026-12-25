import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

abstract interface class RecurringRepository {
  /// All of them, the next one due first and ended ones last, and again after
  /// every change.
  Stream<List<RecurringItem>> watchAll();

  /// Null when it does not exist (any more).
  Future<RecurringTransaction?> find(String id);

  /// Adds it, or replaces the one with the same id, and creates its entries
  /// that are due until [today]. All of it, or nothing.
  Future<Result<void>> save(RecurringTransaction recurring, CalendarDate today);

  /// The entries it has created stay.
  Future<Result<void>> delete(String id);

  /// How many entries are due until [today] and do not exist yet.
  Future<int> countDue(CalendarDate today);

  /// Creates them, and moves the next due dates. All of it, or nothing.
  Future<Result<void>> createDue(CalendarDate today);
}
