import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';

/// The account a new entry begins with: the one used last. Before the first
/// entry it is the oldest one, usually "Cash", which every user starts with.
Future<String?> usualAccountId(
  TransactionRepository transactions,
  AccountRepository accounts,
) async {
  if (await transactions.lastUsedAccountId() case final id?) return id;
  final active = [
    for (final (:account, balance: _) in await accounts.balances())
      if (!account.isArchived) account,
  ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  return active.firstOrNull?.id;
}
