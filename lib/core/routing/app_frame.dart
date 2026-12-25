import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/shared/widgets/page_buttons.dart';

/// The navigation around the tabs: at the bottom on a narrow screen, at the
/// side on a wide one. Every tab keeps its place while another is shown.
class const AppFrame(final StatefulNavigationShell _tabs, {super.key})
    extends StatelessWidget {
  void _open(int index) => _tabs.goBranch(
    index,
    // A tap on the open tab leads back to its first page.
    initialLocation: index == _tabs.currentIndex,
  );

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final tabs = [
      (Icons.home_outlined, Icons.home, texts.tabHome),
      (Icons.receipt_long_outlined, Icons.receipt_long, texts.tabTransactions),
      (Icons.event_note_outlined, Icons.event_note, texts.tabPlan),
      (Icons.bar_chart_outlined, Icons.bar_chart, texts.tabReports),
      (
        Icons.account_balance_wallet_outlined,
        Icons.account_balance_wallet,
        texts.tabAccounts,
      ),
    ];
    final atSide = MediaQuery.widthOf(context) >= AppSizes.sideNavigationFrom;

    return PopScope(
      // Back leads to Home first, and only from there out of the app.
      canPop: _tabs.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _open(0);
      },
      child: atSide
          ? Scaffold(
              floatingActionButton: const AddButton(),
              body: Row(
                children: [
                  NavigationRail(
                    scrollable: true,
                    labelType: NavigationRailLabelType.all,
                    selectedIndex: _tabs.currentIndex,
                    onDestinationSelected: _open,
                    destinations: [
                      for (final (icon, selected, label) in tabs)
                        NavigationRailDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(selected),
                          label: Text(label),
                        ),
                    ],
                  ),
                  Expanded(child: _tabs),
                ],
              ),
            )
          : Scaffold(
              floatingActionButton: const AddButton(),
              body: _tabs,
              bottomNavigationBar: NavigationBar(
                selectedIndex: _tabs.currentIndex,
                onDestinationSelected: _open,
                destinations: [
                  for (final (icon, selected, label) in tabs)
                    NavigationDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selected),
                      label: label,
                    ),
                ],
              ),
            ),
    );
  }
}
