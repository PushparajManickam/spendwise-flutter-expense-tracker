import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/l10n/app_localizations.dart';

String accountTypeName(AccountType type, AppLocalizations texts) =>
    switch (type) {
      AccountType.cash => texts.accountCash,
      AccountType.bank => texts.accountBank,
      AccountType.savings => texts.accountSavings,
      AccountType.creditCard => texts.accountCreditCard,
      AccountType.loan => texts.accountLoan,
    };

class const AccountIcon(final AccountType type, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Icon(switch (type) {
    AccountType.cash => Icons.payments_outlined,
    AccountType.bank => Icons.account_balance_outlined,
    AccountType.savings => Icons.savings_outlined,
    AccountType.creditCard => Icons.credit_card_outlined,
    AccountType.loan => Icons.request_quote_outlined,
  }, color: context.scheme.onSurfaceVariant);
}
