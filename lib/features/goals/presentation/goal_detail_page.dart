import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/presentation/goal_detail_cubit.dart';
import 'package:spendwise/features/goals/presentation/widgets/goal_row.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/amount_text.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/show_message.dart';
import 'package:spendwise/shared/widgets/show_undo.dart';

/// One goal and its contributions.
class const GoalDetailPage({required final String id, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.texts.goal),
      actions: [
        IconButton(
          tooltip: context.texts.edit,
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => unawaited(context.push(Routes.editGoal(id))),
        ),
      ],
    ),
    body: PageBody(
      child: WatchView<GoalDetailCubit, GoalDetail?>(
        builder: (context, detail) => detail == null
            ? MessageView(
                title: context.texts.missingTitle,
                text: context.texts.missingText,
                action: context.texts.goBack,
                onAction: () => closePage(context),
                isProblem: true,
              )
            : _Goal(detail),
      ),
    ),
  );
}

class const _Goal(final GoalDetail _detail) extends StatelessWidget {
  Future<void> _delete(BuildContext context, String id) async {
    final cubit = context.read<GoalDetailCubit>();
    final result = await cubit.delete(id);
    if (!context.mounted) return;
    switch (result) {
      case Ok(:final value):
        showUndo(
          context,
          text: context.texts.contributionDeleted,
          onUndo: () => cubit.restore(value),
        );
      case Err(:final failure):
        showMessage(context, failureText(failure, context.texts));
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final (:progress, :movements) = _detail;
    return ListView(
      padding: listPadding,
      children: [
        const SizedBox(height: AppSizes.medium),
        Sheet(children: [GoalRow(progress)]),
        if (!progress.goal.isArchived)
          Padding(
            padding: const EdgeInsets.all(AppSizes.page),
            child: FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(texts.addContribution),
              onPressed: () =>
                  unawaited(context.push(Routes.contribute(progress.goal.id))),
            ),
          ),
        SectionTitle(texts.contributions),
        Sheet(
          children: [
            if (movements.isEmpty) ItemRow(title: texts.noContributions),
            for (final (:id, :date, :amount, :isTransfer) in movements)
              if (isTransfer)
                ItemRow(
                  title: formatDay(date),
                  subtitle: texts.transfer,
                  trailing: AmountText(amount),
                  onTap: () => unawaited(context.push(Routes.transaction(id))),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: ItemRow(
                        title: formatDay(date),
                        trailing: AmountText(amount),
                      ),
                    ),
                    IconButton(
                      tooltip: texts.deleteContribution(formatDate(date)),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(context, id),
                    ),
                  ],
                ),
          ],
        ),
      ],
    );
  }
}
