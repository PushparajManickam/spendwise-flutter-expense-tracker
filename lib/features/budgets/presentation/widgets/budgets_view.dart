import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/presentation/budgets_cubit.dart';
import 'package:spendwise/features/budgets/presentation/widgets/budget_row.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

/// How the budgets stand this month.
class const BudgetsView({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WatchView<BudgetsCubit, BudgetMonth>(
    builder: (context, month) {
      final texts = context.texts;
      if (month.items.isEmpty) {
        return MessageView(
          title: texts.noBudgetsTitle,
          text: texts.noBudgetsText,
          action: texts.addBudget,
          onAction: () => context.push(Routes.newBudget),
        );
      }
      return ListView(
        padding: listPadding,
        children: [
          SectionTitle(formatMonth(month.month)),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.page,
              0,
              AppSizes.page,
              AppSizes.medium,
            ),
            child: Text(
              texts.monthPassed(
                month.passedPercent!,
                formatRange(month.dates, texts),
              ),
            ),
          ),
          Sheet(
            children: [
              for (final item in month.items)
                BudgetRow.of(
                  item,
                  texts: texts,
                  passedPercent: month.passedPercent,
                  onTap: () =>
                      unawaited(context.push(Routes.budget(item.budget.id))),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(AppSizes.page),
            child: OutlinedButton.icon(
              icon: const Icon(Icons.add),
              label: Text(texts.addBudget),
              onPressed: () => unawaited(context.push(Routes.newBudget)),
            ),
          ),
        ],
      );
    },
  );
}
