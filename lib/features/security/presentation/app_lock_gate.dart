import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/features/security/presentation/app_lock_cubit.dart';
import 'package:spendwise/features/security/presentation/lock_page.dart';

/// Lies over the whole app and covers it while it is locked.
///
/// The app below stays as it is, so a half-filled form is still there
/// afterwards. But it is not drawn, not read aloud, and gets no key or tap.
class const AppLockGate({
  /// Deletes everything, for somebody who has forgotten the PIN.
  required final Future<void> Function() onErase,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();
  late final AppLockCubit _cubit = context.read();
  bool _isCovered = false;

  @override
  void initState() {
    super.initState();
    // Before the router below does the same. So the back button reaches the
    // lock first.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden) _cubit.leave();
    if (state == AppLifecycleState.resumed) _cubit.comeBack();
    // iOS takes its picture for the recent apps now. Android has a setting.
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      setState(() => _isCovered = state != AppLifecycleState.resumed);
    }
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_cubit.state.coversApp) return false;
    final closed = await _navigator.currentState?.maybePop() ?? false;
    if (!closed) await SystemNavigator.pop();
    return true;
  }

  /// Keeps the new back gesture away from the pages below.
  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) =>
      _cubit.state.coversApp;

  @override
  void handleCommitBackGesture() => unawaited(didPopRoute());

  @override
  Widget build(BuildContext context) => BlocBuilder<AppLockCubit, AppLockState>(
    builder: (context, state) => Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: state.coversApp,
          child: TickerMode(
            enabled: !state.coversApp,
            child: Offstage(offstage: state.coversApp, child: widget.child),
          ),
        ),
        if (state.coversApp)
          // Its own messenger. A message of the app must not appear here.
          ScaffoldMessenger(
            child: Navigator(
              key: _navigator,
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => LockPage(onErase: widget.onErase),
              ),
            ),
          ),
        if (_isCovered && state.isOn)
          ColoredBox(color: Theme.of(context).scaffoldBackgroundColor),
      ],
    ),
  );
}
