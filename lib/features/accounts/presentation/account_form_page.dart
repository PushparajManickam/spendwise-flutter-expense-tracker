import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/domain/save_account.dart';
import 'package:spendwise/features/accounts/presentation/account_form_cubit.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_look.dart';
import 'package:spendwise/shared/forms/archive_buttons.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/forms/fields.dart';

/// Adds or edits an account.
class const AccountFormPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<AccountFormCubit>();
    return DraftForm<AccountFormCubit, AccountDraft>(
      title: cubit.isNew ? texts.newAccount : texts.editAccount,
      // The page below shows the account, which is gone now.
      onDeleted: (context) => context.go(Routes.accounts),
      fields: (context, state) {
        final draft = state.draft!;
        return [
          NameField(
            first: state.first!.name,
            error: nameError(state, texts),
            onChanged: (name) =>
                cubit.change(cubit.state.draft!.copyWith(name: name)),
          ),
          ChoiceField(
            label: texts.accountType,
            value: draft.type,
            options: [
              for (final type in AccountType.values)
                (type, accountTypeName(type, texts)),
            ],
            // A card or a loan begins as "I owe".
            onChanged: (type) => cubit.change(
              draft.copyWith(
                type: type,
                owes: type.isDebt == draft.type.isDebt ? null : type.isDebt,
              ),
            ),
          ),
          AmountField(
            label: texts.openingBalance,
            hint: texts.openingBalanceHint,
            first: state.first!.amountText,
            error: amountError(state.problems, texts),
            onChanged: (text) =>
                cubit.change(cubit.state.draft!.copyWith(amountText: text)),
          ),
          OwesField(
            owes: draft.owes,
            onChanged: (owes) => cubit.change(draft.copyWith(owes: owes)),
          ),
          if (!cubit.isNew)
            ArchiveButtons(
              isArchived: cubit.isArchived,
              hint: texts.archiveAccountHint,
              usedBy: cubit.usedBy,
              onToggle: cubit.toggleArchived,
              deleteText: texts.deleteAccountText(state.first!.name),
              onDelete: cubit.canDelete ? cubit.delete : null,
            ),
        ];
      },
    );
  }
}
