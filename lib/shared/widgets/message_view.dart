import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';

/// Fills a page that has nothing to list: because it is empty, or because of
/// a problem. It says what is the matter and offers the next step.
class const MessageView({
  required final String title,
  required final String text,

  /// The label of the button. Without [onAction] the button is grey.
  final String? action,
  final VoidCallback? onAction,
  final bool isProblem = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.page),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            spacing: AppSizes.small,
            children: [
              CustomPaint(
                size: const Size(128, 88),
                painter: _AccountBook(
                  entry: context.scheme.outlineVariant,
                  total: context.colors.totalLine,
                  correction: isProblem ? context.scheme.error : null,
                ),
              ),
              const SizedBox(height: AppSizes.small),
              Text(
                title,
                style: context.textStyles.titleMedium,
                textAlign: .center,
              ),
              Text(
                text,
                style: context.textStyles.bodyLarge?.copyWith(
                  color: context.scheme.onSurfaceVariant,
                ),
                textAlign: .center,
              ),
              if (action case final action?)
                Padding(
                  padding: const EdgeInsets.only(top: AppSizes.medium),
                  child: FilledButton(onPressed: onAction, child: Text(action)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Our own picture: a page of an account book with three entries and the
/// double line under the total. A problem is crossed out in red ink.
class const _AccountBook({
  required final Color entry,
  required final Color total,
  required final Color? correction,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 16;
    void bar(double left, double top, double right, double height, Color c) =>
        canvas.drawRRect(
          RRect.fromLTRBR(
            left * unit,
            top * unit,
            right * unit,
            (top + height) * unit,
            Radius.circular(height * unit / 2),
          ),
          Paint()..color = c,
        );

    // A name on the left, an amount on the right.
    for (final (row, name, amount) in [(0, 5, 4), (1, 7, 3), (2, 4, 5)]) {
      final top = 0.5 + row * 2.5;
      bar(0, top, name.toDouble(), 1, entry);
      bar(16.0 - amount, top, 16, 1, entry);
    }
    bar(10, 8.3, 16, 0.5, total);
    bar(10, 9.4, 16, 0.5, total);

    if (correction case final color?) {
      canvas.drawLine(
        Offset(unit, 8 * unit),
        Offset(15 * unit, unit),
        Paint()
          ..color = color
          ..strokeWidth = unit * 0.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_AccountBook old) =>
      old.entry != entry || old.total != total || old.correction != correction;
}
