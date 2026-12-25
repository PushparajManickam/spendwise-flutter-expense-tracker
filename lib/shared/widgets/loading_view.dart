import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';

/// Shown while a page reads its data. Most pages are ready before it appears,
/// so nothing flickers.
class const LoadingView({super.key}) extends StatefulWidget {
  @override
  State<LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<LoadingView> {
  late final Timer _wait;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _wait = Timer(
      const Duration(milliseconds: 300),
      () => setState(() => _visible = true),
    );
  }

  @override
  void dispose() {
    _wait.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _visible
      ? Center(
          child: CircularProgressIndicator(
            semanticsLabel: context.texts.loading,
          ),
        )
      : const SizedBox.shrink();
}
