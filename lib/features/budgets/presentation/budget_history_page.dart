import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/presentation/budget_history_cubit.dart';
import 'package:spendwise/features/budgets/presentation/widgets/budget_row.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

/// The last 12 months of a budget, each with the limit that applied then.
class const BudgetHistoryPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final history = switch (context.watch<BudgetHistoryCubit>().state) {
      Ready(:final value) => value,
      _ => null,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(
          history == null
              ? texts.budget
              : texts.budgetFor(budgetName(history.category, texts)),
        ),
        actions: [
          if (history != null)
            IconButton(
              tooltip: texts.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  unawaited(context.push(Routes.editBudget(history.budget.id))),
            ),
        ],
      ),
      body: PageBody(
        child: WatchView<BudgetHistoryCubit, BudgetHistory?>(
          builder: (context, history) => history == null
              ? MessageView(
                  title: texts.missingTitle,
                  text: texts.missingText,
                  action: texts.goBack,
                  onAction: () => closePage(context),
                  isProblem: true,
                )
              : _Months(history),
        ),
      ),
    );
  }
}

class const _Months(final BudgetHistory _history) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final planned = [
      for (final one in _history.budget.limits)
        if (_history.currentMonth < one.month) one,
    ]..sort((a, b) => a.month < b.month ? -1 : 1);
    return ListView(
      padding: listPadding,
      children: [
        if (planned.isNotEmpty) ...[
          SectionTitle(texts.plannedLimits),
          Sheet(
            children: [
              for (final one in planned)
                ItemRow(
                  title: one.onlyThisMonth
                      ? texts.onlyIn(formatMonth(one.month))
                      : texts.fromMonthOn(formatMonth(one.month)),
                  trailing: AmountText(one.limit!),
                ),
            ],
          ),
        ],
        SectionTitle(texts.last12Months),
        Sheet(
          children: [
            for (final (:month, :dates, :spent, :limit) in _history.months)
              if (limit == null)
                ItemRow(
                  title: formatMonth(month),
                  subtitle: texts.withoutBudget,
                  trailing: AmountText(spent),
                  onTap: () => _open(context, dates.from.iso, dates.until.iso),
                )
              else
                BudgetRow(
                  title: formatMonth(month),
                  status: BudgetStatus(spent: spent, limit: limit),
                  onTap: () => _open(context, dates.from.iso, dates.until.iso),
                ),
          ],
        ),
      ],
    );
  }

  /// The entries behind a month.
  void _open(BuildContext context, String from, String until) => context.go(
    Routes.filteredTransactions(
      category: _history.budget.categoryId,
      from: from,
      until: until,
    ),
  );
}
