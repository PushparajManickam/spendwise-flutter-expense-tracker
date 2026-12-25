import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';

/// All accounts with their balances.
class AccountsCubit(final AccountRepository _repository)
    extends WatchCubit<List<AccountBalance>> {
  @override
  Stream<List<AccountBalance>> open() => _repository.watchBalances();
}
