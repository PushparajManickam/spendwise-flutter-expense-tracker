import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';

/// A part of a whole. The same percentage always stands beside it as text, so
/// a screen reader skips the bar.
class const ShareBar(
  final int percent, {
  final Color? color,

  /// A line at this percentage, for example how much of a month has passed.
  final int? mark,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final bar = LinearProgressIndicator(
      // A share can be larger than everything together: over a budget, or
      // after refunds of another category.
      value: (percent / 100).clamp(0, 1),
      minHeight: 6,
      borderRadius: const BorderRadius.all(Radius.circular(3)),
      color: color,
      backgroundColor: scheme.surfaceContainerHighest,
    );
    return ExcludeSemantics(
      child: mark == null
          ? bar
          : SizedBox(
              height: 14,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  bar,
                  Align(
                    alignment: AlignmentDirectional(mark! / 50 - 1, 0),
                    child: Container(
                      width: 4,
                      height: 14,
                      decoration: BoxDecoration(
                        color: scheme.onSurface,
                        // Stands out from the bar in every colour.
                        border: Border.symmetric(
                          vertical: BorderSide(
                            color: scheme.surfaceContainerLowest,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
