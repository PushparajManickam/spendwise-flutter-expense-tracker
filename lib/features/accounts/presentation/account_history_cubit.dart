import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';

/// One account and its newest entries. The list grows when the user reaches
/// its end.
class AccountHistoryCubit(
  final AccountRepository _repository,
  final String _accountId,
) extends WatchCubit<AccountHistory?> {
  static const _step = 50;
  int _limit = _step;

  @override
  Stream<AccountHistory?> open() =>
      _repository.watchHistory(_accountId, limit: _limit);

  void loadMore() {
    // Fewer entries than asked for: that was the end, or more are on the way.
    if (state case Ready(:final value?) when value.items.length == _limit) {
      _limit += _step;
      follow();
    }
  }
}
