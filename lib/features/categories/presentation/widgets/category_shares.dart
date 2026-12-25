import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/category_colors.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_icon.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/percent.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/share_bar.dart';

/// Categories with their amount and their share, largest first. A tap opens
/// the entries behind a line.
class const CategoryShares({
  /// Largest first.
  required final List<CategoryTotal> totals,
  required final DateRange dates,
  required final String empty,

  /// More categories than this are put together. Null shows all.
  final int? most,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (totals.isEmpty) return Sheet(children: [ItemRow(title: empty)]);
    // One category more would only replace the line "All others".
    final shown = most == null || totals.length <= most! + 1
        ? totals
        : totals.take(most!);
    final rest = totals.skip(shown.length);
    // A category below zero, because of refunds, is no part of a whole. With
    // it the other shares would be more than 100% together.
    final whole = totals
        .where((one) => !one.amount.isNegative)
        .fold(Money.zero, (sum, one) => sum + one.amount);
    return Sheet(
      children: [
        for (final (:category, :amount) in shown)
          _Share(
            whole: whole,
            dates: dates,
            name: category.name,
            amount: amount,
            color: categoryColor(category.color, context.scheme.brightness),
            icon: CategoryIcon(category.look),
            categoryId: category.id,
          ),
        if (rest.isNotEmpty)
          _Share(
            whole: whole,
            dates: dates,
            name: context.texts.otherCategories,
            amount: rest.fold(Money.zero, (sum, one) => sum + one.amount),
            color: context.scheme.outline,
            icon: const SizedBox(width: 40, child: Icon(Icons.more_horiz)),
          ),
      ],
    );
  }
}

class const _Share({
  required final Money whole,
  required final DateRange dates,
  required final String name,
  required final Money amount,
  required final Color color,
  required final Widget icon,

  /// Null opens all entries of the period.
  final String? categoryId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final percent = amount.isNegative
        ? null
        : percentOf(amount.paise, whole.paise);
    return ItemRow(
      leading: icon,
      title: name,
      subtitle: percent == null ? null : context.texts.percent(percent),
      trailing: AmountText(amount),
      below: percent == null ? null : ShareBar(percent, color: color),
      onTap: () => context.go(
        Routes.filteredTransactions(
          category: categoryId,
          from: dates.from.iso,
          until: dates.until.iso,
        ),
      ),
    );
  }
}
