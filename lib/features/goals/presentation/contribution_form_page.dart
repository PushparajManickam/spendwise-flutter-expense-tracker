import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_field.dart';
import 'package:spendwise/features/goals/domain/add_contribution.dart';
import 'package:spendwise/features/goals/presentation/contribution_form_cubit.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/forms/fields.dart';

/// Adds money to a goal.
class const ContributionFormPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<ContributionFormCubit>();
    return DraftForm<ContributionFormCubit, ContributionDraft>(
      title: texts.addContribution,
      fields: (context, state) {
        final draft = state.draft!;
        final problems = state.problems;
        String? when(TransactionProblem problem, String text) =>
            problems.contains(problem) ? text : null;
        return [
          Text(cubit.goal.name, style: context.textStyles.titleMedium),
          AmountField(
            label: texts.amount,
            first: state.first!.amountText,
            autofocus: true,
            error:
                amountError(problems, texts) ??
                when(TransactionProblem.amountZero, texts.amountZero),
            onChanged: (text) =>
                cubit.change(cubit.state.draft!.copyWith(amountText: text)),
          ),
          if (cubit.goal.accountId case final to?)
            AccountField(
              label: texts.fromAccount,
              selectedId: draft.fromAccountId,
              exceptId: to,
              error:
                  when(
                    TransactionProblem.accountMissing,
                    texts.accountMissing,
                  ) ??
                  when(TransactionProblem.sameAccount, texts.sameAccount),
              onChanged: (id) =>
                  cubit.change(cubit.state.draft!.copyWith(fromAccountId: id)),
            ),
          DateField(
            label: texts.date,
            value: draft.date,
            today: cubit.today,
            last: cubit.today,
            error: when(TransactionProblem.dateInFuture, texts.dateInFuture),
            onChanged: (date) =>
                cubit.change(cubit.state.draft!.copyWith(date: date)),
          ),
          Text(
            cubit.goal.accountId == null
                ? texts.contributionIsNote
                : texts.contributionIsTransfer,
          ),
        ];
      },
    );
  }
}
