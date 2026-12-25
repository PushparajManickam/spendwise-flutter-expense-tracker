import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/money.dart';

extension TransactionRowMapper on TransactionRow {
  Transaction toEntity({List<String> photos = const []}) => Transaction(
    id: id,
    details: switch (type) {
      'income' => Income(categoryId!),
      'expense' => Expense(categoryId!),
      'refund' => Refund(categoryId!),
      _ => Transfer(toAccountId!),
    },
    amount: Money(amountMinor),
    date: .parse(occurredOn),
    accountId: accountId,
    note: note,
    photos: photos,
    createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt, isUtc: true),
  );
}

extension TransactionMapper on Transaction {
  TransactionsCompanion toRow(DateTime now) {
    final (type, categoryId, toAccountId) = switch (details) {
      Income(:final categoryId) => ('income', categoryId, null),
      Expense(:final categoryId) => ('expense', categoryId, null),
      Refund(:final categoryId) => ('refund', categoryId, null),
      Transfer(:final toAccountId) => ('transfer', null, toAccountId),
    };
    return TransactionsCompanion(
      id: Value(id),
      type: Value(type),
      amountMinor: Value(amount.paise),
      occurredOn: Value(date.iso),
      accountId: Value(accountId),
      toAccountId: Value(toAccountId),
      categoryId: Value(categoryId),
      note: Value(note),
      createdAt: Value(createdAt.millisecondsSinceEpoch),
      updatedAt: Value(now.millisecondsSinceEpoch),
    );
  }
}
