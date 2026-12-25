import 'package:equatable/equatable.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/recurring/domain/recurring_repository.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/typed_text.dart';

enum RecurringProblem { endBeforeStart }

/// What the form holds. The date of the [entry] is the first due date.
final class const RecurringDraft({
  required final TransactionDraft entry,
  final Frequency frequency = Frequency.monthly,
  final CalendarDate? end,
  final bool remind = false,
}) extends Equatable {
  factory of(RecurringTransaction plan) => RecurringDraft(
    entry: TransactionDraft.of(
      Transaction(
        id: plan.id,
        details: plan.details,
        amount: plan.amount,
        date: plan.start,
        accountId: plan.accountId,
        note: plan.note,
        createdAt: plan.createdAt,
      ),
    ),
    frequency: plan.frequency,
    end: plan.end,
    remind: plan.remind,
  );

  RecurringDraft copyWith({
    TransactionDraft? entry,
    Frequency? frequency,
    bool? remind,
  }) => RecurringDraft(
    entry: entry ?? this.entry,
    frequency: frequency ?? this.frequency,
    end: end,
    remind: remind ?? this.remind,
  );

  /// Null means without an end.
  RecurringDraft withEnd(CalendarDate? end) => RecurringDraft(
    entry: entry,
    frequency: frequency,
    end: end,
    remind: remind,
  );

  @override
  List<Object?> get props => [entry, frequency, end, remind];
}

/// Checks a plan, stores it and creates what is already due.
final class const SaveRecurring(
  final RecurringRepository _repository,
  final Clock _now,
  final String Function() _newId,
) {
  CalendarDate get _today => CalendarDate.of(_now());

  /// All problems at once.
  Set<Enum> check(RecurringDraft draft) => {
    ...checkEntry(draft.entry),
    if (draft.end case final end? when end < draft.entry.date)
      RecurringProblem.endBeforeStart,
  };

  /// How many entries saving creates at once. The form shows it.
  int dueNow(RecurringDraft draft, {RecurringTransaction? original}) {
    final next = _firstFree(draft, original);
    return occurrences(draft.entry.date, draft.frequency)
        .takeWhile(
          (date) => date <= _today && (draft.end == null || date <= draft.end!),
        )
        .where((date) => next == null || next <= date)
        .length;
  }

  /// The first day for which this plan may create an entry. A change counts
  /// for the future only, so an edited plan does not begin again.
  CalendarDate? _firstFree(RecurringDraft draft, RecurringTransaction? old) {
    if (old == null) return null;
    final next = old.nextDue;
    final isSameRhythm =
        old.start == draft.entry.date && old.frequency == draft.frequency;
    // Entries can still be waiting, after the user said "Not now".
    if (next != null && (isSameRhythm || next <= _today)) return next;
    final todayExists =
        (old.end == null || _today <= old.end!) &&
        occurrences(
          old.start,
          old.frequency,
        ).takeWhile((date) => date <= _today).contains(_today);
    return todayExists ? _today.addDays(1) : _today;
  }

  /// [original] is the stored version when a plan is edited.
  Future<Result<void>> call(
    RecurringDraft draft, {
    RecurringTransaction? original,
  }) async {
    final problems = check(draft);
    if (problems.isNotEmpty) return Err(InvalidInput(problems));

    final RecurringDraft(:entry, :frequency, :end) = draft;
    final free = _firstFree(draft, original);
    final next = occurrences(
      entry.date,
      frequency,
    ).firstWhere((date) => free == null || free <= date);
    return await _repository.save(
      RecurringTransaction(
        id: original?.id ?? _newId(),
        createdAt: original?.createdAt ?? _now(),
        details: detailsOf(entry),
        amount: readAmount(entry.amountText).money!,
        accountId: entry.accountId!,
        note: entry.note.trim(),
        frequency: frequency,
        start: entry.date,
        end: end,
        nextDue: end != null && end < next ? null : next,
        // It would come every day.
        remind: draft.remind && frequency != Frequency.daily,
      ),
      _today,
    );
  }
}
