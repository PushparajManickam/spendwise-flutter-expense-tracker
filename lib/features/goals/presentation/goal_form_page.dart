import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_field.dart';
import 'package:spendwise/features/goals/domain/save_goal.dart';
import 'package:spendwise/features/goals/presentation/goal_form_cubit.dart';
import 'package:spendwise/shared/forms/archive_buttons.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/forms/fields.dart';

/// Adds or edits a savings goal.
class const GoalFormPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<GoalFormCubit>();
    return DraftForm<GoalFormCubit, GoalDraft>(
      title: cubit.isNew ? texts.newGoal : texts.editGoal,
      // The page below shows the goal, which is gone now.
      onDeleted: (context) => context.go(Routes.goals),
      fields: (context, state) {
        final draft = state.draft!;
        final problems = state.problems;
        void change(GoalDraft Function(GoalDraft draft) change) =>
            cubit.change(change(cubit.state.draft!));
        return [
          NameField(
            first: state.first!.name,
            error: nameError(state, texts),
            onChanged: (name) => change((draft) => draft.copyWith(name: name)),
          ),
          AmountField(
            label: texts.targetAmount,
            first: state.first!.targetText,
            error:
                amountError(problems, texts) ??
                (problems.contains(GoalProblem.targetZero)
                    ? texts.amountZero
                    : null),
            onChanged: (text) =>
                change((draft) => draft.copyWith(targetText: text)),
          ),
          DateField(
            label: texts.targetDate,
            value: draft.targetDate,
            today: cubit.today,
            error: problems.contains(GoalProblem.dateInPast)
                ? texts.dateInPast
                : null,
            onChanged: (date) => change((draft) => draft.withDate(date)),
            onRemoved: () => change((draft) => draft.withDate(null)),
          ),
          AccountField(
            label: texts.goalAccount,
            selectedId: draft.accountId,
            onChanged: (id) => change((draft) => draft.withAccount(id)),
            onRemoved: () => change((draft) => draft.withAccount(null)),
          ),
          Text(texts.goalAccountHint),
          if (!cubit.isNew)
            ArchiveButtons(
              isArchived: cubit.isArchived,
              hint: texts.archiveGoalHint,
              onToggle: cubit.toggleArchived,
              deleteText: cubit.lostContributions == 0
                  ? texts.deleteGoalText(state.first!.name)
                  : texts.deleteGoalAndText(
                      cubit.lostContributions,
                      state.first!.name,
                    ),
              onDelete: cubit.delete,
            ),
        ];
      },
    );
  }
}
