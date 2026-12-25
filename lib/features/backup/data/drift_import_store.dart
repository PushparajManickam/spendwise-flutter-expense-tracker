import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/data/account_mapper.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/backup/domain/entry_exchange.dart';
import 'package:spendwise/features/categories/data/category_mapper.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/transactions/data/transaction_mapper.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';

final class const DriftImportStore(final AppDatabase _db, final Clock _now)
    implements ImportStore {
  @override
  Future<Result<void>> addAll({
    required List<Account> accounts,
    required List<Category> categories,
    required List<Transaction> entries,
  }) {
    final now = _now();
    return guard(
      () => _db.transaction(
        () => _db.batch(
          (batch) => batch
            ..insertAll(_db.accounts, [for (final a in accounts) a.toRow(now)])
            ..insertAll(_db.categories, [
              for (final c in categories) c.toRow(now),
            ])
            ..insertAll(_db.transactions, [
              for (final e in entries) e.toRow(now),
            ]),
        ),
      ),
    );
  }
}
