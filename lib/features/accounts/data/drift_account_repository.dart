import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/data/account_mapper.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/used_by.dart';

final class const DriftAccountRepository(
  final AppDatabase _db,
  final TransactionRepository _transactions,
  final Clock _now,
) implements AccountRepository {
  Selectable<AccountBalance> get _balances => _db.accountBalances().map(
    (row) => (account: row.a.toEntity(), balance: Money(row.balanceMinor)),
  );

  @override
  Stream<List<AccountBalance>> watchBalances() => _balances.watch();

  @override
  Future<List<AccountBalance>> balances() => _balances.get();

  @override
  Stream<AccountHistory?> watchHistory(String id, {required int limit}) =>
      _db.watchTogether(
        {_db.accounts, _db.transactions, _db.transactionPhotos, _db.categories},
        () async {
          final account = (await balances())
              .where((item) => item.account.id == id)
              .firstOrNull;
          if (account == null) return null;
          final items = await _transactions.history(id, limit: limit);
          return (account: account, items: items);
        },
      );

  @override
  Future<bool> isUsed(String id) => _db.accountIsUsed(id).getSingle();

  @override
  Future<List<UsedBy>> usedBy(String id) => _db
      .accountUsers(id)
      .map((row) => (kind: UserKind.values.byName(row.kind), name: row.name))
      .get();

  @override
  Future<Result<void>> save(Account account) => guard(
    () => _db.into(_db.accounts).insertOnConflictUpdate(account.toRow(_now())),
  );

  @override
  Future<Result<void>> delete(String id) => guard(
    () => (_db.delete(_db.accounts)..where((a) => a.id.equals(id))).go(),
  );
}
