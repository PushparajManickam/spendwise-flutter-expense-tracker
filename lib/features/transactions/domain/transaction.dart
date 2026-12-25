import 'package:equatable/equatable.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';

enum TransactionType { income, expense, refund, transfer }

/// The part that differs from type to type. A transfer has no category and an
/// expense has no second account, so a wrong mix cannot even be written down.
sealed class const TransactionDetails() extends Equatable {
  TransactionType get type;
}

final class const Income(final String categoryId) extends TransactionDetails {
  @override
  TransactionType get type => .income;
  @override
  List<Object?> get props => [categoryId];
}

final class const Expense(final String categoryId) extends TransactionDetails {
  @override
  TransactionType get type => .expense;
  @override
  List<Object?> get props => [categoryId];
}

final class const Refund(final String categoryId) extends TransactionDetails {
  @override
  TransactionType get type => .refund;
  @override
  List<Object?> get props => [categoryId];
}

final class const Transfer(
  final String toAccountId, {

  /// Set when the transfer is a contribution to a savings goal.
  final String? goalId,
}) extends TransactionDetails {
  @override
  TransactionType get type => .transfer;
  @override
  List<Object?> get props => [toAccountId, goalId];
}

/// Where an entry came from that nobody typed. The due date stays when the
/// recurring transaction is deleted.
typedef DueSource = ({String? recurringId, CalendarDate dueOn});

final class const Transaction({
  required final String id,
  required final TransactionDetails details,
  required final Money amount,
  required final CalendarDate date,
  required final String accountId,
  required final DateTime createdAt,
  final String note = '',
  final List<String> photos = const [],
  final DueSource? source,
}) extends Equatable {
  @override
  List<Object?> get props => [
    id,
    details,
    amount,
    date,
    accountId,
    createdAt,
    note,
    photos,
    source,
  ];
}
