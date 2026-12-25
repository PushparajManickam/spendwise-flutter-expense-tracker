import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';

/// Shows that something takes a moment. It keeps its place when it is hidden,
/// so that nothing jumps, and then it stands still. A hidden bar that moves
/// would cost battery.
class const BusyBar({required final bool isBusy, super.key})
    extends StatelessWidget
    implements PreferredSizeWidget {
  static const _height = 4.0;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) => Visibility.maintain(
    visible: isBusy,
    child: LinearProgressIndicator(
      minHeight: _height,
      value: isBusy ? null : 0,
      semanticsLabel: context.texts.working,
    ),
  );
}
