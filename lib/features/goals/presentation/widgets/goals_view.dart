import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/goals/domain/goal.dart';
import 'package:spendwise/features/goals/presentation/goals_cubit.dart';
import 'package:spendwise/features/goals/presentation/widgets/goal_row.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

/// All goals: open ones, completed ones, archived ones.
class const GoalsView({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      WatchView<GoalsCubit, List<GoalProgress>>(
        builder: (context, all) {
          final texts = context.texts;
          if (all.isEmpty) {
            return MessageView(
              title: texts.noGoalsTitle,
              text: texts.noGoalsText,
              action: texts.addGoal,
              onAction: () => context.push(Routes.newGoal),
            );
          }
          final active = all.where((one) => !one.goal.isArchived);
          return ListView(
            padding: listPadding,
            children: [
              for (final (title, goals) in [
                (texts.openGoals, active.where((one) => !one.isCompleted)),
                (texts.completedGoals, active.where((one) => one.isCompleted)),
                (texts.archived, all.where((one) => one.goal.isArchived)),
              ])
                if (goals.isNotEmpty) ...[
                  SectionTitle(title),
                  Sheet(
                    children: [
                      for (final one in goals)
                        GoalRow(
                          one,
                          onTap: () =>
                              unawaited(context.push(Routes.goal(one.goal.id))),
                        ),
                    ],
                  ),
                ],
              Padding(
                padding: const EdgeInsets.all(AppSizes.page),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(texts.addGoal),
                  onPressed: () => unawaited(context.push(Routes.newGoal)),
                ),
              ),
            ],
          );
        },
      );
}
