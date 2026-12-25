import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_shares.dart';
import 'package:spendwise/features/reports/domain/report.dart';
import 'package:spendwise/features/reports/domain/report_calendar.dart';
import 'package:spendwise/features/reports/presentation/reports_cubit.dart';
import 'package:spendwise/features/reports/presentation/widgets/report_texts.dart';
import 'package:spendwise/shared/forms/fields.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/amount_chart.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/choose_dates.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/on_resume.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/page_buttons.dart';
import 'package:spendwise/shared/widgets/period_switcher.dart';

/// Income and spending of any period, and the savings of the last year.
class const ReportsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => OnResume(
    onResume: () => context.read<ReportsCubit>().follow(),
    child: Scaffold(
      appBar: AppBar(
        title: Text(context.texts.tabReports),
        actions: const [SettingsButton()],
      ),
      body: PageBody(
        child: WatchView<ReportsCubit, Report>(
          builder: (context, report) {
            final texts = context.texts;
            return ListView(
              padding: listPadding,
              children: [
                _Period(report),
                _Sums(report),
                // One part would repeat the two sums above it.
                if (report.parts.length > 1) ...[
                  SectionTitle(texts.incomeAndSpending),
                  _Course(report),
                ],
                SectionTitle(texts.byCategory),
                CategoryShares(
                  totals: report.spendingByCategory,
                  dates: report.dates,
                  empty: texts.noSpendingInPeriod,
                ),
                SectionTitle(texts.incomeByCategory),
                CategoryShares(
                  totals: report.incomeByCategory,
                  dates: report.dates,
                  empty: texts.noIncomeInPeriod,
                ),
                SectionTitle(texts.byAccount),
                _Accounts(report),
                SectionTitle(texts.savingsByMonth),
                _Savings(report),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class const _Period(final Report _report) extends StatelessWidget {
  Future<void> _chooseDates(BuildContext context) async {
    final cubit = context.read<ReportsCubit>();
    final Report(:dates, :today) = _report;
    final tomorrow = today.addDays(1);
    final chosen = await chooseDates(
      context,
      // The rest of a running month cannot be chosen.
      current: (
        from: dates.from,
        until: tomorrow < dates.until ? tomorrow : dates.until,
      ),
      today: today,
    );
    if (chosen != null && !cubit.isClosed) cubit.showDates(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<ReportsCubit>();
    final Report(:period, :calendar, :dates) = _report;
    final name = periodName(dates, period, calendar, texts);
    final days = formatRange(dates, texts);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSizes.page),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ChoiceField(
              label: texts.period,
              value: period,
              options: [
                (ReportPeriod.day, texts.day),
                (ReportPeriod.week, texts.week),
                (ReportPeriod.month, texts.month),
                (ReportPeriod.year, texts.year),
                (ReportPeriod.custom, texts.customPeriod),
              ],
              onChanged: (chosen) => chosen == ReportPeriod.custom
                  ? _chooseDates(context)
                  : cubit.show(chosen),
            ),
          ),
        ),
        PeriodSwitcher(
          title: name,
          // Otherwise the name of the month would be misleading.
          subtitle:
              calendar.monthStartDay != 1 &&
                  period != ReportPeriod.day &&
                  name != days
              ? days
              : null,
          backText: texts.previousPeriod,
          forwardText: texts.nextPeriod,
          onBack: _report.hasEarlier ? cubit.back : null,
          onForward: _report.hasLater ? cubit.forward : null,
        ),
        if (period == ReportPeriod.custom)
          TextButton(
            onPressed: () => _chooseDates(context),
            child: Text(texts.changeDates),
          ),
      ],
    );
  }
}

class const _Sums(final Report _report) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final Report(:sums, :before, :isRunning) = _report;
    final name = periodName(
      before.dates,
      _report.period,
      _report.calendar,
      texts,
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.small),
      child: Sheet(
        children: [
          ItemRow(
            title: isRunning ? texts.incomeSoFar : texts.income,
            subtitle:
                changeText(
                  sums.income,
                  before.income,
                  name: name,
                  isRunning: isRunning,
                  texts: texts,
                ) ??
                texts.noIncomeIn(name),
            subtitleLines: null,
            trailing: AmountText(sums.income, isIncome: true),
          ),
          ItemRow(
            title: isRunning ? texts.spendingSoFar : texts.spending,
            subtitle:
                changeText(
                  sums.spending,
                  before.spending,
                  name: name,
                  isRunning: isRunning,
                  texts: texts,
                ) ??
                texts.noSpendingIn(name),
            subtitleLines: null,
            trailing: AmountText(-sums.spending),
          ),
          if (sums.savings.isNegative)
            ItemRow(title: texts.moreSpent(formatMoney(-sums.savings)))
          else
            ItemRow(title: texts.saved, trailing: AmountText(sums.savings)),
        ],
      ),
    );
  }
}

/// Income beside spending, for each part of the period.
class const _Course(final Report _report) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final Report(:part, :calendar) = _report;
    return AmountChart(
      empty: texts.noEntriesInPeriod,
      series: [
        (name: texts.income, color: context.colors.incomeBar),
        (name: texts.spending, color: context.colors.spendingBar),
      ],
      parts: [
        for (final PeriodSums(:dates, :income, :spending) in _report.parts)
          (
            name: periodName(dates, part, calendar, texts),
            short: shortPeriodName(dates, part, calendar),
            amounts: [income, spending],
          ),
      ],
    );
  }
}

class const _Accounts(final Report _report) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return Sheet(
      children: [
        if (_report.accounts.isEmpty) ItemRow(title: texts.noEntriesInPeriod),
        for (final (:id, :name, :income, :spending) in _report.accounts)
          ItemRow(
            title: name,
            subtitle: [
              texts.nameAndAmount(texts.income, formatMoney(income)),
              texts.nameAndAmount(texts.spending, formatMoney(spending)),
            ].join('\n'),
            subtitleLines: null,
            onTap: () => context.go(
              Routes.filteredTransactions(
                account: id,
                from: _report.dates.from.iso,
                until: _report.dates.until.iso,
              ),
            ),
          ),
      ],
    );
  }
}

/// Always the last 12 months. A bar below the line is a month with more
/// spending than income.
class const _Savings(final Report _report) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AmountChart(
    empty: context.texts.noSavings,
    series: [(name: context.texts.saved, color: context.scheme.primary)],
    parts: [
      for (final month in _report.lastMonths)
        (
          name: periodName(
            month.dates,
            ReportPeriod.month,
            _report.calendar,
            context.texts,
          ),
          short: shortPeriodName(
            month.dates,
            ReportPeriod.month,
            _report.calendar,
          ),
          amounts: [month.savings],
        ),
    ],
  );
}
