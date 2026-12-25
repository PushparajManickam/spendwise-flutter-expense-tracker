import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/recurring/presentation/recurring_cubit.dart';
import 'package:spendwise/features/recurring/presentation/widgets/frequency_name.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/presentation/widgets/entry_icon.dart';
import 'package:spendwise/features/transactions/presentation/widgets/transaction_list.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

/// What is due soon, and all recurring transactions.
class const RecurringView({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      WatchView<RecurringCubit, RecurringOverview>(
        builder: (context, plans) => plans.all.isEmpty
            ? MessageView(
                title: context.texts.noRecurringTitle,
                text: context.texts.noRecurringText,
                action: context.texts.addRecurring,
                onAction: () => context.push(Routes.newRecurring),
              )
            : ListView(
                padding: listPadding,
                children: [
                  SectionTitle(context.texts.comingUp),
                  _ComingUp(plans.comingUp),
                  SectionTitle(context.texts.allRecurring),
                  Sheet(children: [for (final item in plans.all) _Plan(item)]),
                  Padding(
                    padding: const EdgeInsets.all(AppSizes.page),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.add),
                      label: Text(context.texts.addRecurring),
                      onPressed: () =>
                          unawaited(context.push(Routes.newRecurring)),
                    ),
                  ),
                ],
              ),
      );
}

/// The next 30 days. A daily payment alone fills 30 rows, so the first ones
/// stand for all until the user wants to see more.
class const _ComingUp(final List<UpcomingPayment> _payments)
    extends StatefulWidget {
  @override
  State<_ComingUp> createState() => _ComingUpState();
}

class _ComingUpState extends State<_ComingUp> {
  static const _first = 5;
  bool _isAllShown = false;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final payments = widget._payments;
    if (payments.isEmpty) {
      return Sheet(children: [ItemRow(title: texts.nothingDue)]);
    }
    return Sheet(
      children: [
        for (final (:dueOn, :item)
            in _isAllShown ? payments : payments.take(_first))
          _Row(item, subtitle: formatDay(dueOn)),
        if (payments.length > _first)
          TextButton(
            onPressed: () => setState(() => _isAllShown = !_isAllShown),
            child: Text(
              _isAllShown ? texts.showLess : texts.showAll(payments.length),
            ),
          ),
      ],
    );
  }
}

class const _Plan(final RecurringItem _item) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final plan = _item.recurring;
    return _Row(
      _item,
      subtitle: [
        frequencyName(plan.frequency, texts),
        if (_item.toAccountName case final to?)
          texts.fromTo(_item.accountName, to)
        else
          _item.accountName,
        if (plan.nextDue case final next?)
          texts.nextOn(formatDate(next))
        else
          texts.ended,
        if (plan.remind && plan.nextDue != null) texts.withReminder,
      ].join(', '),
    );
  }
}

class const _Row(final RecurringItem _item, {required final String subtitle})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ItemRow(
    leading: EntryIcon(_item.category),
    title: recurringName(_item, context.texts),
    subtitle: subtitle,
    trailing: AmountText(
      signed(_item.recurring.details, _item.recurring.amount),
      isIncome: _item.recurring.details is Income,
    ),
    onTap: () => unawaited(context.push(Routes.recurring(_item.recurring.id))),
  );
}
