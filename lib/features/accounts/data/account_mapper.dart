import 'package:drift/drift.dart';
import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/shared/models/money.dart';

const Map<AccountType, String> _typeNames = {
  AccountType.cash: 'cash',
  AccountType.bank: 'bank',
  AccountType.savings: 'savings',
  AccountType.creditCard: 'credit_card',
  AccountType.loan: 'loan',
};

extension AccountRowMapper on AccountRow {
  Account toEntity() => Account(
    id: id,
    name: name,
    type: _typeNames.entries.firstWhere((e) => e.value == type).key,
    openingBalance: Money(openingBalanceMinor),
    createdAt: DateTime.fromMillisecondsSinceEpoch(createdAt, isUtc: true),
    archivedAt: switch (archivedAt) {
      final at? => DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
      null => null,
    },
  );
}

extension AccountMapper on Account {
  AccountsCompanion toRow(DateTime now) => AccountsCompanion.insert(
    id: id,
    name: name,
    type: _typeNames[type]!,
    currencyCode: 'INR', // The only one, at first.
    openingBalanceMinor: openingBalance.paise,
    archivedAt: Value(archivedAt?.millisecondsSinceEpoch),
    createdAt: createdAt.millisecondsSinceEpoch,
    updatedAt: now.millisecondsSinceEpoch,
  );
}
