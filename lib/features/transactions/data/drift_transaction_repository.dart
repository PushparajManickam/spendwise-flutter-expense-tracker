import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/database/guard.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/transactions/data/transaction_mapper.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/money.dart';

final class const DriftTransactionRepository(
  final AppDatabase _db,
  final Clock _now,
) implements TransactionRepository {
  Selectable<TransactionItem> _items(TransactionFilter filter, int limit) => _db
      .transactionItems((t, a, b, c) {
        final text = _lower(filter.text.trim());
        // `instr` and not LIKE, where "%" and "_" would match anything.
        Expression<bool> has(Expression<String> column) =>
            FunctionCallExpression<int>('instr', [
              column.lower(),
              Variable(text),
            ]).isBiggerThanValue(0);
        return [
          if (text.isNotEmpty)
            [t.note, c.name, a.name, b.name].map(has).reduce((x, y) => x | y),
          if (filter.accountId case final id?)
            t.accountId.equals(id) | t.toAccountId.equals(id),
          if (filter.categoryId case final id?) t.categoryId.equals(id),
          if (filter.dates case (:final from, :final until))
            t.occurredOn.isBiggerOrEqualValue(from.iso) &
                t.occurredOn.isSmallerThanValue(until.iso),
        ].fold(const Constant(true), (all, one) => all & one);
      }, limit)
      .map(
        (row) => _item(
          row.t,
          accountName: row.accountName,
          toAccountName: row.toAccountName,
          category: (row.categoryName, row.categoryIcon, row.categoryColor),
          photoCount: row.photoCount,
        ),
      );

  @override
  Stream<List<TransactionItem>> watch(
    TransactionFilter filter, {
    required int limit,
  }) => _items(filter, limit).watch();

  @override
  Future<List<TransactionItem>> list(
    TransactionFilter filter, {
    required int limit,
  }) => _items(filter, limit).get();

  @override
  Stream<List<AccountHistoryItem>> watchHistory(
    String accountId, {
    required int limit,
  }) => _db
      .accountHistory(accountId, limit)
      .map(
        (row) => (
          item: _item(
            row.t,
            accountName: row.accountName,
            toAccountName: row.toAccountName,
            category: (row.categoryName, row.categoryIcon, row.categoryColor),
            photoCount: row.photoCount,
          ),
          change: Money(row.deltaMinor),
          balanceAfter: Money(row.balanceMinor!),
        ),
      )
      .watch();

  @override
  Future<Transaction?> find(String id) => _db.transaction(() async {
    final row = await (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final photos =
        await (_db.select(_db.transactionPhotos)
              ..where((p) => p.transactionId.equals(id))
              ..orderBy([(p) => OrderingTerm(expression: p.position)]))
            .get();
    return row.toEntity(photos: [for (final photo in photos) photo.fileName]);
  });

  @override
  Future<String?> lastUsedAccountId() =>
      _db.lastUsedAccount().getSingleOrNull();

  @override
  Future<Set<String>> photoNames() async => {
    for (final photo in await _db.select(_db.transactionPhotos).get())
      photo.fileName,
  };

  @override
  Future<Result<void>> save(Transaction transaction) => guard(
    () => _db.transaction(() async {
      await _db
          .into(_db.transactions)
          .insertOnConflictUpdate(transaction.toRow(_now()));
      await (_db.delete(
        _db.transactionPhotos,
      )..where((p) => p.transactionId.equals(transaction.id))).go();
      for (final (position, fileName) in transaction.photos.indexed) {
        await _db
            .into(_db.transactionPhotos)
            .insert(
              TransactionPhotosCompanion.insert(
                transactionId: transaction.id,
                position: position,
                fileName: fileName,
              ),
            );
      }
    }),
  );

  @override
  Future<Result<Transaction>> delete(String id) => guard(
    () => _db.transaction(() async {
      final entry = await find(id);
      if (entry == null) throw const FormatException('already deleted');
      await (_db.delete(_db.transactions)..where((t) => t.id.equals(id))).go();
      return entry;
    }),
  );
}

/// Like `lower` in SQLite, which knows A to Z only.
String _lower(String text) =>
    text.replaceAllMapped(RegExp('[A-Z]'), (m) => m[0]!.toLowerCase());

TransactionItem _item(
  TransactionRow row, {
  required String accountName,
  required String? toAccountName,
  required (String?, String?, String?) category,
  required int photoCount,
}) => (
  transaction: row.toEntity(),
  accountName: accountName,
  toAccountName: toAccountName,
  category: switch (category) {
    (final name?, final icon?, final color?) => (
      name: name,
      icon: icon,
      color: color,
    ),
    _ => null,
  },
  photoCount: photoCount,
);
