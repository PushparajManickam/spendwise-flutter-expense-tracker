import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/shared/models/used_by.dart';

abstract interface class AccountRepository {
  /// All accounts sorted by name, archived ones too, and again after every
  /// change.
  Stream<List<AccountBalance>> watchBalances();

  /// The same, once.
  Future<List<AccountBalance>> balances();

  /// The account and its newest [limit] entries, and again after every change.
  /// Null when the account does not exist (any more).
  Stream<AccountHistory?> watchHistory(String id, {required int limit});

  /// Whether an entry uses it. Then it can only be archived.
  Future<bool> isUsed(String id);

  /// What still needs it. As long as there is something, it stays active.
  Future<List<UsedBy>> usedBy(String id);

  /// Adds it, or replaces the one with the same id.
  Future<Result<void>> save(Account account);

  Future<Result<void>> delete(String id);
}
