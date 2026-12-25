import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/budgets/presentation/widgets/budget_row.dart';
import 'package:spendwise/features/dashboard/domain/dashboard.dart';
import 'package:spendwise/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:spendwise/features/dashboard/presentation/widgets/category_shares.dart';
import 'package:spendwise/features/dashboard/presentation/widgets/spending_chart.dart';
import 'package:spendwise/features/transactions/presentation/widgets/transaction_list.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/on_resume.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/page_buttons.dart';

/// Where the user stands: the balance today, and one month in detail.
class const DashboardPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => OnResume(
    onResume: () => context.read<DashboardCubit>().follow(),
    child: Scaffold(
      appBar: AppBar(
        title: Text(context.texts.tabHome),
        actions: const [SettingsButton()],
      ),
      body: PageBody(
        child: WatchView<DashboardCubit, DashboardData>(
          builder: (context, board) => ListView(
            padding: listPadding,
            children: [
              _Total(board),
              _MonthSwitcher(board),
              _MonthSums(board),
              if (board.budgets.items.isNotEmpty) ...[
                SectionTitle(context.texts.budgets),
                _Budgets(board),
              ],
              SectionTitle(context.texts.byDay),
              SpendingChart(board),
              SectionTitle(context.texts.byCategory),
              CategoryShares(board),
              SectionTitle(context.texts.recentEntries),
              _Recent(board),
            ],
          ),
        ),
      ),
    ),
  );
}

class const _Total(final DashboardData _board) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSizes.page),
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.texts.totalBalance,
            style: context.textStyles.titleSmall,
          ),
          AmountText(_board.totalBalance, isTotal: true),
          if (_board.archivedWithBalance > 0)
            Text(context.texts.includesArchived(_board.archivedWithBalance)),
        ],
      ),
    ),
  );
}

class const _MonthSwitcher(final DashboardData _board) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<DashboardCubit>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.small),
      child: Row(
        children: [
          IconButton(
            tooltip: texts.previousMonth,
            icon: const Icon(Icons.chevron_left),
            onPressed: _board.firstMonth < _board.month
                ? () => cubit.move(-1)
                : null,
          ),
          Expanded(
            child: Semantics(
              header: true,
              liveRegion: true,
              child: Column(
                children: [
                  Text(
                    formatMonth(_board.month),
                    style: context.textStyles.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  // Otherwise the name of the month would be misleading.
                  if (_board.dates.from.day != 1)
                    Text(
                      formatRange(_board.dates, texts),
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: texts.nextMonth,
            icon: const Icon(Icons.chevron_right),
            onPressed: _board.month < _board.currentMonth
                ? () => cubit.move(1)
                : null,
          ),
        ],
      ),
    );
  }
}

class const _MonthSums(final DashboardData _board) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final savings = _board.savings;
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.small),
      child: Sheet(
        children: [
          ItemRow(
            title: texts.income,
            trailing: AmountText(_board.income, isIncome: true),
          ),
          ItemRow(
            title: texts.spending,
            trailing: AmountText(-_board.spending),
          ),
          if (savings.isNegative)
            ItemRow(title: texts.moreSpent(formatMoney(-savings)))
          else
            ItemRow(title: texts.saved, trailing: AmountText(savings)),
        ],
      ),
    );
  }
}

/// The most important ones. All of them are on the Plan tab.
class const _Budgets(final DashboardData _board) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Sheet(
    children: [
      for (final item in _board.budgets.items.take(3))
        BudgetRow.of(
          item,
          texts: context.texts,
          passedPercent: _board.budgets.passedPercent,
          onTap: () => unawaited(context.push(Routes.budget(item.budget.id))),
        ),
    ],
  );
}

class const _Recent(final DashboardData _board) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final dates = _board.dates;
    return Sheet(
      children: [
        for (final item in _board.recent)
          TransactionRow((
            item: item,
            amount: signedAmount(item.transaction),
            note: formatShortDate(item.transaction.date),
          )),
        if (_board.recent.isEmpty)
          ItemRow(title: texts.noEntriesInMonth)
        else
          ItemRow(
            title: texts.allEntries,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(
              Routes.filteredTransactions(
                from: dates.from.iso,
                until: dates.until.iso,
              ),
            ),
          ),
      ],
    );
  }
}
