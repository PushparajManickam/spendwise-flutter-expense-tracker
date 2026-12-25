import 'package:equatable/equatable.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/money.dart';

/// Which entries a list shows. All parts apply together.
final class const TransactionFilter({
  /// Part of a note, a category name or an account name.
  final String text = '',

  /// Finds both sides of a transfer.
  final String? accountId,
  final String? categoryId,
  final DateRange? dates,
}) extends Equatable {
  bool get isEmpty => this == const TransactionFilter();

  @override
  List<Object?> get props => [text, accountId, categoryId, dates];
}

/// An entry with the names a list shows. A transfer has no category.
typedef TransactionItem = ({
  Transaction transaction,
  String accountName,
  String? toAccountName,
  CategoryLook? category,
  int photoCount,
});

/// An entry as one account sees it.
typedef AccountHistoryItem = ({
  TransactionItem item,

  /// What it changed in this account, below zero for money that left.
  Money change,
  Money balanceAfter,
});

abstract interface class TransactionRepository {
  /// The newest [limit] matches, and again after every change.
  Stream<List<TransactionItem>> watch(
    TransactionFilter filter, {
    required int limit,
  });

  /// The same, once.
  Future<List<TransactionItem>> list(
    TransactionFilter filter, {
    required int limit,
  });

  /// The newest [limit] entries of an account, with the balance after each.
  Stream<List<AccountHistoryItem>> watchHistory(
    String accountId, {
    required int limit,
  });

  /// With its photos. Null when it does not exist (any more).
  Future<Transaction?> find(String id);

  /// The active account of the entry that was added last.
  Future<String?> lastUsedAccountId();

  /// The files of all entries.
  Future<Set<String>> photoNames();

  /// Adds it, or replaces the one with the same id.
  Future<Result<void>> save(Transaction transaction);

  /// Gives back what was deleted. Saving that again is the undo.
  Future<Result<Transaction>> delete(String id);
}
