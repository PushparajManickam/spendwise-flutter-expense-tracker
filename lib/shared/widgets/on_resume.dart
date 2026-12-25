import 'package:material_ui/material_ui.dart';

/// Calls [onResume] when the app comes back to the front. Overnight, another
/// day or month may have begun.
class const OnResume({
  required final VoidCallback onResume,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<OnResume> createState() => _OnResumeState();
}

class _OnResumeState extends State<OnResume> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => widget.onResume());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
