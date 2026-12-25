import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_icon.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

typedef TransactionLine = ({
  TransactionItem item,

  /// Below zero for money that left.
  Money amount,
  String? note,
});

/// The amount of an entry as the whole purse sees it. A transfer changes
/// nothing there, so it has no minus.
Money signedAmount(Transaction entry) =>
    entry.details is Expense ? -entry.amount : entry.amount;

/// Entries under the day they belong to. Only the visible rows are built.
class const TransactionList({
  required final List<TransactionLine> items,

  /// Called near the end, once for each number of [items].
  required final VoidCallback onEnd,
  final Widget? header,
  super.key,
}) extends StatefulWidget {
  @override
  State<TransactionList> createState() => _TransactionListState();
}

class _TransactionListState extends State<TransactionList> {
  int _endReachedAt = -1;

  bool _onScroll(ScrollNotification scroll) {
    final count = widget.items.length;
    if (scroll.metrics.extentAfter < 600 && _endReachedAt != count) {
      _endReachedAt = count;
      widget.onEnd();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    return NotificationListener(
      onNotification: _onScroll,
      child: ListView.builder(
        padding: listPadding,
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?widget.header,
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSizes.page),
                    child: Text(context.texts.noEntriesTitle),
                  ),
              ],
            );
          }
          final line = items[index - 1];
          final date = line.item.transaction.date;
          final isNewDay =
              index == 1 || items[index - 2].item.transaction.date != date;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isNewDay) SectionTitle(formatDay(date)),
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSizes.page,
                  right: AppSizes.page,
                  bottom: 1,
                ),
                child: Material(
                  color: context.scheme.surfaceContainerLowest,
                  child: TransactionRow(line),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One entry. A tap opens it.
class const TransactionRow(final TransactionLine _line, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final (:item, :amount, :note) = _line;
    final entry = item.transaction;
    return ItemRow(
      leading: switch (item.category) {
        final look? => CategoryIcon(look),
        null => CircleAvatar(
          backgroundColor: context.scheme.surfaceContainerHighest,
          foregroundColor: context.scheme.onSurface,
          child: const Icon(Icons.swap_horiz),
        ),
      },
      title: item.category?.name ?? texts.transfer,
      subtitle: [
        ?note,
        if (entry.details is Refund) texts.refund,
        if (item.toAccountName case final to?)
          texts.fromTo(item.accountName, to)
        else if (note == null) // The history of an account has its name on top.
          item.accountName,
        if (item.photoCount > 0) texts.photoCount(item.photoCount),
        if (entry.note.isNotEmpty) entry.note,
      ].join(', '),
      trailing: AmountText(amount, isIncome: entry.details is Income),
      onTap: () => unawaited(context.push(Routes.transaction(entry.id))),
    );
  }
}
