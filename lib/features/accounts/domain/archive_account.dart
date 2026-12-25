import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';

/// Hides an account from forms, or brings it back. It refuses while something
/// still needs it: a recurring transaction, for example, goes on creating
/// entries.
final class const ArchiveAccount(
  final AccountRepository _repository,
  final Clock _now,
) {
  Future<Result<void>> call(Account account) async {
    if (account.isArchived) {
      return await _repository.save(account.withArchivedAt(null));
    }
    if ((await _repository.usedBy(account.id)).isNotEmpty) {
      return const Err(StillInUse());
    }
    return await _repository.save(account.withArchivedAt(_now()));
  }
}
