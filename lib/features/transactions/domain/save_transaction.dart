import 'package:equatable/equatable.dart';
import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';

enum TransactionProblem {
  amountZero,
  accountMissing,
  toAccountMissing,
  categoryMissing,
  sameAccount,
  dateInFuture,
  dateTooOld,
  noteTooLong,
}

/// What the form holds. It may be incomplete or wrong.
///
/// It remembers the category for each kind and the second account, so a tap on
/// the wrong type loses nothing.
final class const TransactionDraft({
  required final CalendarDate date,
  final TransactionType type = TransactionType.expense,
  final String amountText = '',
  final String? accountId,
  final String? toAccountId,
  final String? incomeCategoryId,
  final String? expenseCategoryId,
  final String note = '',
  final List<String> photos = const [],
}) extends Equatable {
  factory of(Transaction entry) => TransactionDraft(
    date: entry.date,
    type: entry.details.type,
    amountText: entry.amount.asInput,
    accountId: entry.accountId,
    toAccountId: switch (entry.details) {
      Transfer(:final toAccountId) => toAccountId,
      _ => null,
    },
    incomeCategoryId: switch (entry.details) {
      Income(:final categoryId) => categoryId,
      _ => null,
    },
    expenseCategoryId: switch (entry.details) {
      Expense(:final categoryId) || Refund(:final categoryId) => categoryId,
      _ => null,
    },
    note: entry.note,
    photos: entry.photos,
  );

  /// The category for the chosen type. A transfer has none.
  String? get categoryId => switch (type) {
    TransactionType.income => incomeCategoryId,
    TransactionType.expense || TransactionType.refund => expenseCategoryId,
    TransactionType.transfer => null,
  };

  TransactionDraft copyWith({
    CalendarDate? date,
    TransactionType? type,
    String? amountText,
    String? accountId,
    String? toAccountId,
    String? incomeCategoryId,
    String? expenseCategoryId,
    String? note,
    List<String>? photos,
  }) => TransactionDraft(
    date: date ?? this.date,
    type: type ?? this.type,
    amountText: amountText ?? this.amountText,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId ?? this.toAccountId,
    incomeCategoryId: incomeCategoryId ?? this.incomeCategoryId,
    expenseCategoryId: expenseCategoryId ?? this.expenseCategoryId,
    note: note ?? this.note,
    photos: photos ?? this.photos,
  );

  @override
  List<Object?> get props => [
    date,
    type,
    amountText,
    accountId,
    toAccountId,
    incomeCategoryId,
    expenseCategoryId,
    note,
    photos,
  ];
}

/// The rules that an entry and a recurring transaction share. The rules for the
/// date differ.
Set<Enum> checkEntry(TransactionDraft draft) {
  final (:money, :problem) = readAmount(draft.amountText);
  final isTransfer = draft.type == TransactionType.transfer;
  return {
    ?problem,
    if (money == Money.zero) TransactionProblem.amountZero,
    if (draft.accountId == null) TransactionProblem.accountMissing,
    if (isTransfer && draft.toAccountId == null)
      TransactionProblem.toAccountMissing,
    if (!isTransfer && draft.categoryId == null)
      TransactionProblem.categoryMissing,
    if (isTransfer &&
        draft.accountId != null &&
        draft.accountId == draft.toAccountId)
      TransactionProblem.sameAccount,
    if (draft.date < CalendarDate.parse(Limits.firstDate))
      TransactionProblem.dateTooOld,
    if (draft.note.trim().runes.length > Limits.noteLength)
      TransactionProblem.noteTooLong,
  };
}

/// Only for a draft without problems.
TransactionDetails detailsOf(TransactionDraft draft) => switch (draft.type) {
  TransactionType.income => Income(draft.categoryId!),
  TransactionType.expense => Expense(draft.categoryId!),
  TransactionType.refund => Refund(draft.categoryId!),
  TransactionType.transfer => Transfer(draft.toAccountId!),
};

/// Checks a draft and stores it. The rules of a valid entry live here.
final class const SaveTransaction(
  final TransactionRepository _repository,
  final Clock _now,
  final String Function() _newId,
) {
  /// All problems at once. [original] is the stored version when an entry is
  /// edited.
  Set<Enum> check(TransactionDraft draft, {Transaction? original}) => {
    ...checkEntry(draft),
    // An old entry may keep a date that a wrong clock put in the future.
    if (CalendarDate.of(_now()) < draft.date && draft.date != original?.date)
      TransactionProblem.dateInFuture,
  };

  Future<Result<void>> call(
    TransactionDraft draft, {
    Transaction? original,
  }) async {
    final problems = check(draft, original: original);
    if (problems.isNotEmpty) return Err(InvalidInput(problems));

    return await _repository.save(
      Transaction(
        id: original?.id ?? _newId(),
        createdAt: original?.createdAt ?? _now(),
        amount: readAmount(draft.amountText).money!,
        date: draft.date,
        accountId: draft.accountId!,
        note: draft.note.trim(),
        photos: draft.photos,
        source: original?.source,
        details: switch ((detailsOf(draft), original?.details)) {
          // Still money for the same goal, as long as it goes to its account.
          (Transfer(:final toAccountId), final Transfer old)
              when toAccountId == old.toAccountId =>
            old,
          (final details, _) => details,
        },
      ),
    );
  }
}
