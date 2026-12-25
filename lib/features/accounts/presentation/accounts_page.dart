import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/presentation/accounts_cubit.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_look.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/page_buttons.dart';

/// All accounts: money first, then debts, then the archived ones.
class const AccountsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.texts.tabAccounts),
      actions: const [SettingsButton()],
    ),
    body: PageBody(
      child: WatchView<AccountsCubit, List<AccountBalance>>(
        builder: (context, all) => all.isEmpty
            ? MessageView(
                title: context.texts.noAccountsTitle,
                text: context.texts.noAccountsText,
                action: context.texts.addAccount,
                onAction: () => context.push(Routes.newAccount),
              )
            : _Accounts(all),
      ),
    ),
  );
}

class const _Accounts(final List<AccountBalance> _all) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final active = _all.where((item) => !item.account.isArchived);
    return ListView(
      padding: listPadding,
      children: [
        for (final (title, items) in [
          (
            texts.accountsMoney,
            active.where((item) => !item.account.type.isDebt),
          ),
          (
            texts.accountsDebts,
            active.where((item) => item.account.type.isDebt),
          ),
          (texts.archived, _all.where((item) => item.account.isArchived)),
        ])
          if (items.isNotEmpty) ...[
            SectionTitle(title),
            Sheet(
              children: [
                for (final item in items) _AccountRow(item),
                if (items.length > 1)
                  ItemRow(
                    title: texts.sum,
                    trailing: AmountText(
                      items.fold(Money.zero, (sum, i) => sum + i.balance),
                    ),
                  ),
              ],
            ),
          ],
        Padding(
          padding: const EdgeInsets.all(AppSizes.page),
          child: OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: Text(texts.addAccount),
            onPressed: () => unawaited(context.push(Routes.newAccount)),
          ),
        ),
      ],
    );
  }
}

class const _AccountRow(final AccountBalance _item) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ItemRow(
    leading: AccountIcon(_item.account.type),
    title: _item.account.name,
    subtitle: accountTypeName(_item.account.type, context.texts),
    trailing: AmountText(_item.balance),
    onTap: () => unawaited(context.push(Routes.account(_item.account.id))),
  );
}
