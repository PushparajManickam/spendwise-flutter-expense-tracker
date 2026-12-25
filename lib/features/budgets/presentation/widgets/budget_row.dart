import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_icon.dart';
import 'package:spendwise/l10n/app_localizations.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/share_bar.dart';

String budgetName(CategoryLook? category, AppLocalizations texts) =>
    category?.name ?? texts.allSpending;

/// "₹758.00 left" or "Over by ₹242.00".
String remainingText(BudgetStatus status, AppLocalizations texts) =>
    status.level == BudgetLevel.over
    ? texts.overBy(formatMoney(-status.remaining))
    : texts.amountLeft(formatMoney(status.remaining));

/// How one budget stands in one month.
class const BudgetRow({
  required final String title,
  required final BudgetStatus status,
  final Widget? leading,

  /// How much of the month has passed. Null for a month that is over.
  final int? passedPercent,
  final VoidCallback? onTap,
  super.key,
}) extends StatelessWidget {
  /// With the icon of its category.
  factory of(
    BudgetItem item, {
    required AppLocalizations texts,
    int? passedPercent,
    VoidCallback? onTap,
    Key? key,
  }) => BudgetRow(
    title: budgetName(item.category, texts),
    status: item.status,
    leading: BudgetIcon(item.category),
    passedPercent: passedPercent,
    onTap: onTap,
    key: key,
  );

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return ItemRow(
      leading: leading,
      title: title,
      subtitle: [
        remainingText(status, texts),
        texts.percentOfAmount(status.percent, formatMoney(status.limit)),
      ].join(', '),
      subtitleLines: null,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AmountText(status.spent),
          // Not only by the colour of the bar.
          if (status.level != BudgetLevel.fine)
            Icon(
              status.level == BudgetLevel.near
                  ? Icons.warning_amber
                  : Icons.error_outline,
              color: status.level == BudgetLevel.over
                  ? context.scheme.error
                  : null,
              semanticLabel: status.level == BudgetLevel.near
                  ? texts.nearlyUsed
                  : texts.usedUp,
            ),
        ],
      ),
      // If the bar is behind the line, the money lasts.
      below: ShareBar(
        status.percent,
        color: status.level == BudgetLevel.over ? context.scheme.error : null,
        mark: passedPercent,
      ),
      onTap: onTap,
    );
  }
}

class const BudgetIcon(final CategoryLook? _category, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (_category) {
    final look? => CategoryIcon(look),
    null => CircleAvatar(
      backgroundColor: context.scheme.primary,
      foregroundColor: context.scheme.onPrimary,
      child: const Icon(Icons.donut_large),
    ),
  };
}
