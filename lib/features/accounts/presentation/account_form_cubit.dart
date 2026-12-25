import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/accounts/domain/archive_account.dart';
import 'package:spendwise/features/accounts/domain/save_account.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/models/used_by.dart';

/// Adds or edits an account. Without an id it is a new one.
class AccountFormCubit(
  final AccountRepository _repository,
  final SaveAccount _save,
  final ArchiveAccount _archive,
  final String? _id,
) extends DraftCubit<AccountDraft> {
  Account? _original;
  bool _isUsed = true;

  /// What has to be ended before it can be archived.
  List<UsedBy> usedBy = const [];

  bool get isNew => _id == null;
  bool get isArchived => _original?.isArchived ?? false;

  /// An account with entries can only be archived.
  bool get canDelete => !_isUsed;

  @override
  Future<AccountDraft?> load() async {
    final id = _id;
    if (id == null) return const AccountDraft();
    final original = (await _repository.balances())
        .where((item) => item.account.id == id)
        .firstOrNull
        ?.account;
    if (original == null) return null;
    _original = original;
    _isUsed = await _repository.isUsed(id);
    usedBy = await _repository.usedBy(id);
    return AccountDraft(
      name: original.name,
      type: original.type,
      amountText: original.openingBalance.asInput,
      owes: original.openingBalance.isNegative,
    );
  }

  @override
  Set<Enum> check(AccountDraft draft) => _save.check(draft);

  @override
  Future<Result<void>> save(AccountDraft draft) =>
      _save(draft, original: _original);

  /// Hides the account from forms, or brings it back.
  Future<void> toggleArchived() => run(() => _archive(_original!));

  Future<void> delete() =>
      run(() => _repository.delete(_id!), done: DraftStatus.deleted);
}
