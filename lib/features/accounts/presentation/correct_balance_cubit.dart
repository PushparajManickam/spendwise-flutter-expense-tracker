import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/accounts/domain/correct_balance.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';

/// The form for the real balance of an account.
class CorrectBalanceCubit(
  final AccountRepository _repository,
  final CorrectBalance _correct,
  final String _id,
) extends DraftCubit<BalanceDraft> {
  /// It begins with the balance that the app calculated.
  @override
  Future<BalanceDraft?> load() async {
    final balance = (await _repository.balances())
        .where((item) => item.account.id == _id)
        .firstOrNull
        ?.balance;
    if (balance == null) return null;
    return (amountText: balance.asInput, owes: balance.isNegative);
  }

  @override
  Set<Enum> check(BalanceDraft draft) => _correct.check(draft);

  @override
  Future<Result<void>> save(BalanceDraft draft) => _correct(_id, draft);
}
