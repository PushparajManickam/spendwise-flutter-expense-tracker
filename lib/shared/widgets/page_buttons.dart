import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';

/// Stands at the top of every tab.
class const SettingsButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.texts.settingsTitle,
    icon: const Icon(Icons.settings_outlined),
    onPressed: () => unawaited(context.push(Routes.settings)),
  );
}

/// Adds an entry. It is on every tab, and on the page of an account, which
/// then is filled in.
class const AddButton({final String? accountId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FloatingActionButton(
    tooltip: context.texts.addEntry,
    onPressed: () =>
        unawaited(context.push(Routes.newTransaction(account: accountId))),
    child: const Icon(Icons.add),
  );
}
