import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/category_colors.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_icon.dart';
import 'package:spendwise/features/dashboard/domain/dashboard.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/percent.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

/// The five largest categories of the month, and the others together. A tap
/// opens the entries behind a line.
class const CategoryShares(final DashboardData _board, {super.key})
    extends StatelessWidget {
  static const _shown = 5;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final all = _board.categories;
    if (all.isEmpty) {
      return Sheet(children: [ItemRow(title: texts.noSpending)]);
    }
    // One category more would only replace the line "All others".
    final largest = all.length == _shown + 1 ? all : all.take(_shown);
    final rest = all.skip(largest.length);
    return Sheet(
      children: [
        for (final (:category, :amount) in largest)
          _Share(
            board: _board,
            name: category.name,
            amount: amount,
            color: categoryColor(category.color, context.scheme.brightness),
            icon: CategoryIcon(category.look),
            categoryId: category.id,
          ),
        if (rest.isNotEmpty)
          _Share(
            board: _board,
            name: texts.otherCategories,
            amount: rest.fold(Money.zero, (sum, item) => sum + item.amount),
            color: context.scheme.outline,
            icon: const SizedBox(width: 40, child: Icon(Icons.more_horiz)),
          ),
      ],
    );
  }
}

class const _Share({
  required final DashboardData board,
  required final String name,
  required final Money amount,
  required final Color color,
  required final Widget icon,

  /// Null opens all entries of the month.
  final String? categoryId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final percent = percentOf(amount.paise, board.spending.paise);
    return ItemRow(
      leading: icon,
      title: name,
      subtitle: percent == null ? null : context.texts.percent(percent),
      trailing: AmountText(amount),
      below: percent == null
          ? null
          // The percentage is already there as text.
          : ExcludeSemantics(
              child: LinearProgressIndicator(
                // Refunds of another category can make a share larger than
                // everything together.
                value: (percent / 100).clamp(0, 1),
                minHeight: 6,
                borderRadius: const BorderRadius.all(Radius.circular(3)),
                color: color,
                backgroundColor: context.scheme.surfaceContainerHighest,
              ),
            ),
      onTap: () => context.go(
        Routes.filteredTransactions(
          category: categoryId,
          from: board.dates.from.iso,
          until: board.dates.until.iso,
        ),
      ),
    );
  }
}
