import 'package:equatable/equatable.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/money.dart';

enum AccountType {
  cash,
  bank,
  savings,
  creditCard,
  loan;

  /// Money that is owed.
  bool get isDebt => this == creditCard || this == loan;
}

/// A place where money is, or a debt. It does not know its balance: that is a
/// result, and comes as [AccountBalance].
final class const Account({
  required final String id,
  required final String name,
  required final AccountType type,

  /// What it held before its first entry. Below zero for a debt.
  required final Money openingBalance,
  required final DateTime createdAt,
  final DateTime? archivedAt,
}) extends Equatable {
  bool get isArchived => archivedAt != null;

  Account withArchivedAt(DateTime? archivedAt) => Account(
    id: id,
    name: name,
    type: type,
    openingBalance: openingBalance,
    createdAt: createdAt,
    archivedAt: archivedAt,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    type,
    openingBalance,
    createdAt,
    archivedAt,
  ];
}

typedef AccountBalance = ({Account account, Money balance});

/// An account and its newest entries, read at one moment. So the balance at
/// the top always belongs to the list below it.
typedef AccountHistory = ({
  AccountBalance account,
  List<AccountHistoryItem> items,
});
