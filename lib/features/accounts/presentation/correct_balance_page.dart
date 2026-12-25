import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/features/accounts/domain/correct_balance.dart';
import 'package:spendwise/features/accounts/presentation/correct_balance_cubit.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/forms/fields.dart';

/// The user types what is really there.
class const CorrectBalancePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<CorrectBalanceCubit>();
    return DraftForm<CorrectBalanceCubit, BalanceDraft>(
      title: texts.correctBalance,
      fields: (context, state) {
        final draft = state.draft!;
        return [
          Text(texts.correctBalanceText),
          AmountField(
            label: texts.realBalance,
            first: state.first!.amountText,
            autofocus: true,
            error: amountError(state.problems, texts),
            onChanged: (text) =>
                cubit.change((amountText: text, owes: cubit.state.draft!.owes)),
          ),
          OwesField(
            owes: draft.owes,
            onChanged: (owes) =>
                cubit.change((amountText: draft.amountText, owes: owes)),
          ),
        ];
      },
    );
  }
}
