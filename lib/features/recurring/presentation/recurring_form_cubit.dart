import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/services/notifications.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/recurring/domain/recurring_repository.dart';
import 'package:spendwise/features/recurring/domain/save_recurring.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/domain/usual_account.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

/// Adds or edits a recurring transaction. Without an id it is a new one.
class RecurringFormCubit(
  final RecurringRepository _repository,
  final TransactionRepository _transactions,
  final AccountRepository _accounts,
  final SaveRecurring _save,
  final Notifications _notifications,
  final Clock _now,
  final String? _id,
) extends DraftCubit<RecurringDraft> {
  RecurringTransaction? _original;

  bool get isNew => _id == null;

  CalendarDate get today => CalendarDate.of(_now());

  /// How many entries saving creates at once.
  int get dueNow => _save.dueNow(state.draft!, original: _original);

  @override
  Future<RecurringDraft?> load() async {
    if (_id case final id?) {
      _original = await _repository.find(id);
      return _original == null ? null : RecurringDraft.of(_original!);
    }
    return RecurringDraft(
      entry: TransactionDraft(
        date: today,
        accountId: await usualAccountId(_transactions, _accounts),
      ),
    );
  }

  @override
  Set<Enum> check(RecurringDraft draft) => _save.check(draft);

  @override
  Future<Result<void>> save(RecurringDraft draft) =>
      _save(draft, original: _original);

  /// False means that the phone will not show the reminder. The switch stays
  /// on, because the user can allow it later.
  Future<bool> remind({required bool isOn}) async {
    change(state.draft!.copyWith(remind: isOn));
    return !isOn || await _notifications.askPermission();
  }

  Future<void> delete() =>
      run(() => _repository.delete(_id!), done: DraftStatus.deleted);
}
