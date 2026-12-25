import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/app_frame.dart';
import 'package:spendwise/features/settings/presentation/settings_page.dart';
import 'package:spendwise/shared/widgets/message_view.dart';

/// The addresses of all pages.
abstract final class Routes {
  static const home = '/home';
  static const transactions = '/transactions';
  static const accounts = '/accounts';
  static const settings = '/settings';
}

/// The route table. This is the only file in `core/` that knows features.
GoRouter createRouter({String start = Routes.home}) => GoRouter(
  initialLocation: start,
  errorBuilder: (context, _) => Scaffold(
    body: MessageView(
      title: context.texts.pageNotFoundTitle,
      text: context.texts.pageNotFoundText,
      action: context.texts.goHome,
      onAction: () => context.go(Routes.home),
      isProblem: true,
    ),
  ),
  routes: [
    GoRoute(path: '/', redirect: (_, _) => Routes.home),
    StatefulShellRoute.indexedStack(
      builder: (_, _, tabs) => AppFrame(tabs),
      branches: [
        _tab(Routes.home, (context) => context.texts.tabHome),
        _tab(Routes.transactions, (context) => context.texts.tabTransactions),
        _tab(Routes.accounts, (context) => context.texts.tabAccounts),
      ],
    ),
    GoRoute(path: Routes.settings, builder: (_, _) => const SettingsPage()),
  ],
);

StatefulShellBranch _tab(String path, String Function(BuildContext) title) =>
    StatefulShellBranch(
      routes: [
        GoRoute(
          path: path,
          builder: (context, _) => _NotBuiltPage(title(context)),
        ),
      ],
    );

/// Holds the place of a tab until its real page exists.
class const _NotBuiltPage(final String _title) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_title),
      actions: [
        IconButton(
          tooltip: context.texts.settingsTitle,
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => unawaited(context.push(Routes.settings)),
        ),
      ],
    ),
    body: MessageView(
      title: context.texts.notBuiltTitle,
      text: context.texts.notBuiltText,
    ),
  );
}
