import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/photo_store.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

/// Adds or edits an entry. Without an id it is a new one.
class TransactionFormCubit(
  final TransactionRepository _repository,
  final AccountRepository _accounts,
  final SaveTransaction _save,
  final PhotoStore _photos,
  final Clock _now, {
  final String? _id,

  /// The account of a new entry. Without it, the one used last.
  final String? _accountId,
}) extends DraftCubit<TransactionDraft> {
  Transaction? _original;

  bool get isNew => _id == null;

  /// What was deleted. Saving it again is the undo.
  Transaction? deleted;

  CalendarDate get firstDate => CalendarDate.parse(Limits.firstDate);

  CalendarDate get today => CalendarDate.of(_now());

  /// Today. An entry that already lies in the future may keep its date.
  CalendarDate get lastDate {
    final date = _original?.date;
    return date != null && today < date ? date : today;
  }

  @override
  Future<TransactionDraft?> load() async {
    if (_id case final id?) {
      _original = await _repository.find(id);
      return _original == null ? null : TransactionDraft.of(_original!);
    }
    return TransactionDraft(
      date: CalendarDate.of(_now()),
      accountId:
          _accountId ??
          await _repository.lastUsedAccountId() ??
          await _oldestAccountId(),
    );
  }

  /// For the first entry of all: usually "Cash", which every user starts with.
  Future<String?> _oldestAccountId() async {
    final active = [
      for (final (:account, balance: _) in await _accounts.balances())
        if (!account.isArchived) account,
    ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return active.firstOrNull?.id;
  }

  @override
  Set<Enum> check(TransactionDraft draft) =>
      _save.check(draft, original: _original);

  @override
  Future<Result<void>> save(TransactionDraft draft) =>
      _save(draft, original: _original);

  /// For a whole day of receipts: type, date and account stay.
  Future<void> submitAndContinue() {
    final TransactionDraft(:date, :type, :accountId, :toAccountId) =
        state.draft!;
    return submit(
      then: TransactionDraft(
        date: date,
        type: type,
        accountId: accountId,
        toAccountId: toAccountId,
      ),
    );
  }

  Future<void> delete() => run(() async {
    final result = await _repository.delete(_id!);
    if (result case Ok(:final value)) deleted = value;
    return result;
  }, done: DraftStatus.deleted);

  Future<void> addPhoto(PhotoSource source) async {
    final result = await _photos.add(source);
    if (isClosed || state.status != DraftStatus.editing) return;
    switch (result) {
      case Ok(value: final name?):
        final draft = state.draft!;
        change(draft.copyWith(photos: [...draft.photos, name]));
      case Ok():
        break; // The user went back without a photo.
      case Err(:final failure):
        report(failure);
    }
  }

  /// The file stays until the next start. So the change can be thrown away.
  void removePhoto(String name) {
    final draft = state.draft!;
    change(
      draft.copyWith(
        photos: [
          for (final photo in draft.photos)
            if (photo != name) photo,
        ],
      ),
    );
  }
}
