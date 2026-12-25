import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/share_bar.dart';

/// A goal and how far it is.
class const GoalRow(
  final GoalProgress _progress, {
  final VoidCallback? onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final GoalProgress(:goal, :isCompleted, :percent) = _progress;
    return ItemRow(
      leading: CircleAvatar(
        backgroundColor: context.scheme.surfaceContainerHighest,
        foregroundColor: isCompleted
            ? context.colors.income
            : context.scheme.onSurface,
        child: Icon(isCompleted ? Icons.check : Icons.flag_outlined),
      ),
      title: goal.name,
      subtitle: [
        if (isCompleted)
          texts.goalCompleted
        else
          texts.amountLeft(formatMoney(_progress.remaining)),
        texts.percentOfAmount(percent, formatMoney(goal.target)),
        if (goal.targetDate case final date? when !isCompleted)
          texts.untilDate(formatDate(date)),
      ].join(', '),
      subtitleLines: null,
      trailing: AmountText(_progress.saved),
      below: ShareBar(
        percent,
        color: isCompleted ? context.colors.income : null,
      ),
      onTap: onTap,
    );
  }
}
