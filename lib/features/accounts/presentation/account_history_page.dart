import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/presentation/account_history_cubit.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_look.dart';
import 'package:spendwise/features/transactions/presentation/widgets/transaction_list.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/page_buttons.dart';

/// One account: its balance, and every entry with the balance after it.
class const AccountHistoryPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<AccountHistoryCubit, Load<AccountHistory?>>(
        builder: (context, state) {
          final texts = context.texts;
          final account = switch (state) {
            Ready(:final value?) => value.account.account,
            _ => null,
          };
          return Scaffold(
            appBar: AppBar(
              title: Text(account?.name ?? texts.tabAccounts),
              actions: [
                if (account != null)
                  IconButton(
                    tooltip: texts.edit,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        unawaited(context.push(Routes.editAccount(account.id))),
                  ),
              ],
            ),
            floatingActionButton: account == null || account.isArchived
                ? null
                : AddButton(accountId: account.id),
            body: PageBody(
              child: WatchView<AccountHistoryCubit, AccountHistory?>(
                builder: (context, history) => history == null
                    ? MessageView(
                        title: texts.missingTitle,
                        text: texts.missingText,
                        action: texts.goBack,
                        onAction: () => closePage(context),
                        isProblem: true,
                      )
                    : _History(history),
              ),
            ),
          );
        },
      );
}

class const _History(final AccountHistory _history) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TransactionList(
    header: _Header(_history.account),
    items: [
      for (final (:item, :change, :balanceAfter) in _history.items)
        (
          item: item,
          amount: change,
          note: context.texts.balanceAfter(formatMoney(balanceAfter)),
        ),
    ],
    onEnd: () => context.read<AccountHistoryCubit>().loadMore(),
  );
}

class const _Header(final AccountBalance _item) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final (:account, :balance) = _item;
    return Padding(
      padding: const EdgeInsets.all(AppSizes.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSizes.small,
        children: [
          Text(
            account.isArchived
                ? texts.archivedType(accountTypeName(account.type, texts))
                : accountTypeName(account.type, texts),
          ),
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(texts.balance, style: context.textStyles.titleSmall),
                AmountText(balance, isTotal: true),
              ],
            ),
          ),
          Text(texts.openingBalanceIs(formatMoney(account.openingBalance))),
          if (!account.isArchived)
            OutlinedButton(
              onPressed: () =>
                  unawaited(context.push(Routes.correctBalance(account.id))),
              child: Text(texts.correctBalance),
            ),
        ],
      ),
    );
  }
}
