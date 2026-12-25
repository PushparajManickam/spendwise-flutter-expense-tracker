import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/budgets/domain/set_budget_limit.dart';
import 'package:spendwise/features/budgets/presentation/budget_form_cubit.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_field.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/forms/fields.dart';
import 'package:spendwise/shared/models/year_month.dart';
import 'package:spendwise/shared/widgets/ask_before.dart';
import 'package:spendwise/shared/widgets/choice_sheet.dart';
import 'package:spendwise/shared/widgets/item_row.dart';

/// Adds a budget or changes its limit.
class const BudgetFormPage({super.key}) extends StatelessWidget {
  Future<void> _remove(BuildContext context) async {
    final cubit = context.read<BudgetFormCubit>();
    final yes = await askBefore(
      context,
      title: context.texts.removeBudgetTitle,
      text: context.texts.removeBudgetText(formatMonth(cubit.currentMonth)),
      action: context.texts.remove,
    );
    if (yes) await cubit.remove();
  }

  Future<void> _chooseMonth(BuildContext context) async {
    final cubit = context.read<BudgetFormCubit>();
    final month = await showChoices<YearMonth>(
      context,
      title: context.texts.startMonth,
      empty: '',
      rows: (close) => [
        for (var ahead = 0; ahead < 12; ahead++)
          if (cubit.currentMonth.addMonths(ahead) case final month)
            ItemRow(title: formatMonth(month), onTap: () => close(month)),
      ],
    );
    if (month != null && !cubit.isClosed) {
      cubit.change(cubit.state.draft!.copyWith(month: month));
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<BudgetFormCubit>();
    return DraftForm<BudgetFormCubit, BudgetDraft>(
      title: cubit.isNew ? texts.newBudget : texts.editBudget,
      // The page below can be the history of a budget that is gone.
      onDeleted: (context) => context.go(Routes.plan),
      actions: (context, state) => [
        if (!cubit.isNew)
          IconButton(
            tooltip: texts.remove,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _remove(context),
          ),
      ],
      fields: (context, state) {
        final draft = state.draft!;
        final problems = state.problems;
        final month = formatMonth(draft.month);
        final exists = problems.contains(BudgetProblem.alreadyExists)
            ? texts.budgetExists
            : null;
        return [
          if (cubit.isNew) ...[
            ChoiceField(
              label: texts.budgetForWhat,
              value: draft.isOverall,
              options: [(true, texts.allSpending), (false, texts.oneCategory)],
              onChanged: (isOverall) =>
                  cubit.change(draft.copyWith(isOverall: isOverall)),
            ),
            if (!draft.isOverall)
              CategoryField(
                kind: CategoryKind.expense,
                selectedId: draft.categoryId,
                error: problems.contains(BudgetProblem.categoryMissing)
                    ? texts.categoryMissing
                    : exists,
                onChanged: (id) =>
                    cubit.change(cubit.state.draft!.copyWith(categoryId: id)),
              )
            else if (exists != null)
              Text(exists, style: TextStyle(color: context.scheme.error)),
          ],
          AmountField(
            label: texts.limitPerMonth,
            first: state.first!.amountText,
            error:
                amountError(problems, texts) ??
                (problems.contains(BudgetProblem.amountZero)
                    ? texts.amountZero
                    : null),
            onChanged: (text) =>
                cubit.change(cubit.state.draft!.copyWith(amountText: text)),
          ),
          PickField(
            label: texts.startMonth,
            value: month,
            error: problems.contains(BudgetProblem.monthOver)
                ? texts.monthOver
                : null,
            onTap: () => _chooseMonth(context),
          ),
          ChoiceField(
            label: texts.limitCounts,
            value: draft.onlyThisMonth,
            options: [
              (false, texts.fromMonthOn(month)),
              (true, texts.onlyIn(month)),
            ],
            onChanged: (only) =>
                cubit.change(draft.copyWith(onlyThisMonth: only)),
          ),
          Text(texts.budgetHint),
        ];
      },
    );
  }
}
