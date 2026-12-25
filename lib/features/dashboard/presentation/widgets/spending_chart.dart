import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/dashboard/domain/dashboard.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

/// One bar for each day of the month. The list below has the same numbers,
/// for screen readers and for everybody who wants to read them exactly.
class const SpendingChart(final DashboardData _board, {super.key})
    extends StatefulWidget {
  @override
  State<SpendingChart> createState() => _SpendingChartState();
}

class _SpendingChartState extends State<SpendingChart> {
  bool _isListShown = false;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final DashboardData(:days, :dates) = widget._board;
    if (days.every((day) => day == Money.zero)) {
      return Sheet(children: [ItemRow(title: texts.noSpending)]);
    }
    // The bars have no scale at the side. This says how long the longest is.
    final most = days.reduce((a, b) => a.compareTo(b) < 0 ? b : a);
    return Sheet(
      children: [
        if (!most.isNegative && most != Money.zero)
          ItemRow(
            title: texts.highestDay(
              formatShortDate(dates.from.addDays(days.indexOf(most))),
            ),
            trailing: AmountText(most),
          ),
        // A picture says nothing to a screen reader. The list does.
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.medium,
              AppSizes.large,
              AppSizes.medium,
              AppSizes.small,
            ),
            child: SizedBox(height: 160, child: _Bars(widget._board)),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _isListShown = !_isListShown),
          child: Text(_isListShown ? texts.hideList : texts.showList),
        ),
        if (_isListShown)
          for (final (index, amount) in days.indexed)
            if (amount != Money.zero)
              ItemRow(
                title: formatDay(dates.from.addDays(index)),
                trailing: AmountText(amount),
              ),
      ],
    );
  }
}

class const _Bars(final DashboardData _board) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final DashboardData(:days, :dates) = _board;
    final paise = [for (final day in days) day.paise];
    final small = context.textStyles.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return BarChart(
      BarChartData(
        // More refunds than expenses on a day give a bar below the line.
        minY: min(0, paise.reduce(min)).toDouble(),
        maxY: max(0, paise.reduce(max)).toDouble(),
        alignment: BarChartAlignment.spaceBetween,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            HorizontalLine(y: 0, color: scheme.outlineVariant, strokeWidth: 1),
          ],
        ),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          topTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: MediaQuery.textScalerOf(context).scale(24),
              // The first day of each week is enough to find one's way.
              getTitlesWidget: (value, meta) => value.toInt() % 7 != 0
                  ? const SizedBox.shrink()
                  : SideTitleWidget(
                      meta: meta,
                      child: Text(
                        '${dates.from.addDays(value.toInt()).day}',
                        style: small,
                      ),
                    ),
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => scheme.inverseSurface,
            getTooltipItem: (group, _, _, _) => BarTooltipItem(
              '${formatShortDate(dates.from.addDays(group.x))}\n'
              '${formatMoney(days[group.x])}',
              context.textStyles.bodyMedium!.copyWith(
                color: scheme.onInverseSurface,
              ),
            ),
          ),
        ),
        barGroups: [
          for (final (index, day) in days.indexed)
            BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: day.paise.toDouble(), // Only the length of a bar.
                  width: 6,
                  color: scheme.primary,
                  borderRadius: day.isNegative
                      ? const BorderRadius.vertical(bottom: Radius.circular(3))
                      : const BorderRadius.vertical(top: Radius.circular(3)),
                ),
              ],
            ),
        ],
      ),
      duration: Duration.zero,
    );
  }
}
