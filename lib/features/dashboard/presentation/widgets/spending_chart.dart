import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/features/dashboard/domain/dashboard.dart';
import 'package:spendwise/shared/widgets/amount_chart.dart';

/// One bar for each day of the month.
class const SpendingChart(final DashboardData _board, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AmountChart(
    empty: context.texts.noSpending,
    series: [(name: context.texts.spending, color: context.colors.spendingBar)],
    parts: [
      for (final (index, amount) in _board.days.indexed)
        if (_board.dates.from.addDays(index) case final day)
          (name: formatDay(day), short: '${day.day}', amounts: [amount]),
    ],
  );
}
