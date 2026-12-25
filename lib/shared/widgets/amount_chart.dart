import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

/// What the bars mean, for example income and spending.
typedef ChartSeries = ({String name, Color color});

/// One place on the line below the bars, with one amount for each series.
typedef ChartPart = ({String name, String short, List<Money> amounts});

/// Bars over time. The list below has the same numbers, for screen readers
/// and for everybody who wants to read them exactly.
class const AmountChart({
  required final List<ChartSeries> series,
  required final List<ChartPart> parts,

  /// Stands there when all amounts are zero.
  required final String empty,
  super.key,
}) extends StatefulWidget {
  @override
  State<AmountChart> createState() => _AmountChartState();
}

class _AmountChartState extends State<AmountChart>
    with AutomaticKeepAliveClientMixin {
  bool _isListShown = false;

  /// An open list stays open when it is scrolled away. Otherwise the page
  /// would jump on the way back.
  @override
  bool get wantKeepAlive => _isListShown;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final texts = context.texts;
    final AmountChart(:series, :parts, :empty) = widget;
    final used = parts.where(
      (part) => part.amounts.any((amount) => amount != Money.zero),
    );
    if (used.isEmpty) return Sheet(children: [ItemRow(title: empty)]);

    // The bars have no scale at the side. This says how long the longest is.
    var most = (name: '', amount: Money.zero);
    for (final part in used) {
      for (final amount in part.amounts) {
        if (most.amount.compareTo(amount) < 0) {
          most = (name: part.name, amount: amount);
        }
      }
    }
    return Sheet(
      children: [
        if (most.amount != Money.zero)
          ItemRow(
            title: texts.highest(most.name),
            trailing: AmountText(most.amount),
          ),
        if (series.length > 1) _Legend(series),
        // A picture says nothing to a screen reader. The list does.
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.medium,
              AppSizes.large,
              AppSizes.medium,
              AppSizes.small,
            ),
            child: SizedBox(height: 160, child: _Bars(series, parts)),
          ),
        ),
        TextButton(
          onPressed: () {
            setState(() => _isListShown = !_isListShown);
            updateKeepAlive();
          },
          child: Text(_isListShown ? texts.hideList : texts.showList),
        ),
        if (_isListShown)
          for (final part in used)
            if (series.length == 1)
              ItemRow(
                title: part.name,
                trailing: AmountText(part.amounts.single),
              )
            else
              ItemRow(
                title: part.name,
                subtitle: [
                  for (final (index, one) in series.indexed)
                    texts.nameAndAmount(
                      one.name,
                      formatMoney(part.amounts[index]),
                    ),
                ].join('\n'),
                subtitleLines: null,
              ),
      ],
    );
  }
}

class const _Legend(final List<ChartSeries> _series) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSizes.medium),
    child: Wrap(
      spacing: AppSizes.medium,
      children: [
        for (final (:name, :color) in _series)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSizes.small,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.all(Radius.circular(3)),
                ),
              ),
              Text(name, style: context.textStyles.bodyMedium),
            ],
          ),
      ],
    ),
  );
}

class const _Bars(final List<ChartSeries> _series, final List<ChartPart> _parts)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final paise = [
      for (final part in _parts)
        for (final amount in part.amounts) amount.paise,
    ];
    final scaler = MediaQuery.textScalerOf(context);
    // About five labels fit, and fewer with large text.
    final labelEvery = (_parts.length * scaler.scale(1) / 5).ceil();
    final small = context.textStyles.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return BarChart(
      BarChartData(
        // More refunds than expenses give a bar below the line.
        minY: min(0, paise.reduce(min)).toDouble(),
        maxY: max(0, paise.reduce(max)).toDouble(),
        alignment: _parts.length > 14
            ? BarChartAlignment.spaceBetween
            : BarChartAlignment.spaceAround,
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
              reservedSize: scaler.scale(24),
              getTitlesWidget: (value, meta) => value.toInt() % labelEvery != 0
                  ? const SizedBox.shrink()
                  : SideTitleWidget(
                      meta: meta,
                      fitInside: SideTitleFitInsideData.fromTitleMeta(
                        meta,
                        distanceFromEdge: 0,
                      ),
                      child: Text(_parts[value.toInt()].short, style: small),
                    ),
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => scheme.inverseSurface,
            getTooltipItem: (group, _, _, index) => BarTooltipItem(
              [
                _parts[group.x].name,
                if (_series.length > 1) _series[index].name,
                formatMoney(_parts[group.x].amounts[index]),
              ].join('\n'),
              context.textStyles.bodyMedium!.copyWith(
                color: scheme.onInverseSurface,
              ),
            ),
          ),
        ),
        barGroups: [
          for (final (x, part) in _parts.indexed)
            BarChartGroupData(
              x: x,
              barsSpace: 2,
              barRods: [
                for (final (index, amount) in part.amounts.indexed)
                  BarChartRodData(
                    toY: amount.paise.toDouble(), // Only the length of a bar.
                    width: _parts.length > 14 ? 6 : 8,
                    color: _series[index].color,
                    borderRadius: amount.isNegative
                        ? const BorderRadius.vertical(
                            bottom: Radius.circular(3),
                          )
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
