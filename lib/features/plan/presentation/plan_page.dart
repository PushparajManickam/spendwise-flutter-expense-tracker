import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/shared/widgets/on_resume.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/page_buttons.dart';

/// Everything about the future: budgets, recurring transactions and goals.
class const PlanPage({
  required final Widget budgets,
  required final Widget recurring,
  required final Widget goals,
  required final VoidCallback onResume,

  /// Which of the three is open first.
  final int first = 0,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => OnResume(
    onResume: onResume,
    child: DefaultTabController(
      // Another address opens another part, also while the page is open.
      key: ValueKey(first),
      length: 3,
      initialIndex: first,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.texts.tabPlan),
          actions: const [SettingsButton()],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: context.texts.budgets),
              Tab(text: context.texts.recurring),
              Tab(text: context.texts.goals),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final part in [budgets, recurring, goals])
              PageBody(child: part),
          ],
        ),
      ),
    ),
  );
}
