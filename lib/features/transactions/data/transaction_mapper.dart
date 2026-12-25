import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/money.dart';

/// The three columns that a transaction and a recurring one have in common.
extension DetailsColumns on TransactionDetails {
  ({String type, String? categoryId, String? toAccountId}) get columns =>
      switch (this) {
        Income(:final categoryId) ||
        Expense(:final categoryId) ||
        Refund(
          :final categoryId,
        ) => (type: type.name, categoryId: categoryId, toAccountId: null),
        Transfer(:final toAccountId) => (
          type: type.name,
          categoryId: null,
          toAccountId: toAccountId,
        ),
      };
}

extension TransactionRowMapper on TransactionRow {
  Transaction toEntity({List<String> photos = const []}) => Transaction(
    id: id,
    details: switch (type) {
      'income' => Income(categoryId!),
      'expense' => Expense(categoryId!),
      'refund' => Refund(categoryId!),
      _ => Transfer(toAccountId!, goalId: goalId),
    },
    amount: Money(amountMinor),
    date: .parse(occurredOn),
    accountId: accountId,
    note: note,
    photos: photos,
    source: switch (recurringDueOn) {
      final due? => (recurringId: recurringId, dueOn: .parse(due)),
      null => null,
    },
    createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt, isUtc: true),
  );
}

extension TransactionMapper on Transaction {
  TransactionsCompanion toRow(DateTime now) {
    final (:type, :categoryId, :toAccountId) = details.columns;
    return TransactionsCompanion(
      id: Value(id),
      type: Value(type),
      amountMinor: Value(amount.paise),
      occurredOn: Value(date.iso),
      accountId: Value(accountId),
      toAccountId: Value(toAccountId),
      categoryId: Value(categoryId),
      note: Value(note),
      goalId: Value(switch (details) {
        Transfer(:final goalId) => goalId,
        _ => null,
      }),
      recurringId: Value(source?.recurringId),
      recurringDueOn: Value(source?.dueOn.iso),
      createdAt: Value(createdAt.millisecondsSinceEpoch),
      updatedAt: Value(now.millisecondsSinceEpoch),
    );
  }
}
