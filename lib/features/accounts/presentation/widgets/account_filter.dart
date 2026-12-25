import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/presentation/accounts_cubit.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_field.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/widgets/filter_button.dart';

/// Filters a list by account. Archived accounts are offered too, because old
/// entries belong to them.
class const AccountFilter({
  required final String? selectedId,
  required final ValueChanged<String?> onChanged,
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
        return FilterButton(
          label: context.texts.account,
          value: selectedId == null
              ? null
              : all
                        .where((item) => item.account.id == selectedId)
                        .firstOrNull
                        ?.account
                        .name ??
                    context.texts.account,
          onRemove: () => onChanged(null),
          onTap: () async {
            final id = await showAccounts(
              context,
              title: context.texts.account,
              accounts: all,
            );
            if (id != null) onChanged(id);
          },
        );
      },
    ),
  );
}
