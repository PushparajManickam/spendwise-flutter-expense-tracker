import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/presentation/accounts_cubit.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_look.dart';
import 'package:spendwise/shared/forms/fields.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/widgets/choice_sheet.dart';
import 'package:spendwise/shared/widgets/item_row.dart';

/// Shows the chosen account and opens the list of accounts.
class const AccountField({
  required final String label,
  required final String? selectedId,
  required final ValueChanged<String> onChanged,
  final String? error,

  /// Not offered: the other side of a transfer.
  final String? exceptId,

  /// Set when the field may be empty again.
  final VoidCallback? onRemoved,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => AccountsCubit(context.read()),
    child: BlocBuilder<AccountsCubit, Load<List<AccountBalance>>>(
      builder: (context, state) {
        final all = switch (state) {
          Ready(:final value) => value,
          _ => const <AccountBalance>[],
        };
        final selected = all
            .where((item) => item.account.id == selectedId)
            .firstOrNull
            ?.account;
        return PickField(
          label: label,
          value: selected?.name,
          leading: selected == null ? null : AccountIcon(selected.type),
          error: error,
          onRemoved: onRemoved,
          onTap: () => unawaited(_choose(context, all)),
        );
      },
    ),
  );

  Future<void> _choose(BuildContext context, List<AccountBalance> all) async {
    final id = await showAccounts(
      context,
      title: label,
      accounts: [
        for (final item in all)
          if (!item.account.isArchived && item.account.id != exceptId) item,
      ],
    );
    if (id != null) onChanged(id);
  }
}

/// The list of [accounts]. Gives back the id of the chosen one.
Future<String?> showAccounts(
  BuildContext context, {
  required String title,
  required List<AccountBalance> accounts,
}) => showChoices(
  context,
  title: title,
  empty: context.texts.noOtherAccount,
  rows: (close) => [
    for (final (:account, :balance) in accounts)
      ItemRow(
        leading: AccountIcon(account.type),
        title: account.name,
        subtitle: formatMoney(balance),
        onTap: () => close(account.id),
      ),
  ],
);
