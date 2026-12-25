import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/shared/models/money.dart';

/// An amount of money. Every screen shows amounts with this widget.
///
/// Spending has a minus and the colour of normal text, because most entries
/// are spending. Only income is green. A total stands on a double line, as in
/// an account book.
class const AmountText(
  final Money amount, {
  final bool isIncome = false,
  final bool isTotal = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final styles = context.textStyles;
    final text = Text(
      formatMoney(amount),
      style: (isTotal ? styles.displaySmall : styles.bodyLarge)
          ?.merge(amountStyle)
          .copyWith(color: isIncome ? context.colors.income : null),
    );
    // Shrinks if there is no room. An amount that is cut off, or continues on
    // the next line, could be read as another amount.
    return FittedBox(
      fit: .scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: isTotal
          ? CustomPaint(
              painter: _DoubleLine(context.colors.totalLine),
              child: Padding(
                padding: const EdgeInsets.only(bottom: _DoubleLine.height),
                child: text,
              ),
            )
          : text,
    );
  }
}

class const _DoubleLine(final Color color) extends CustomPainter {
  static const height = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas
      ..drawRect(.fromLTWH(0, size.height - height, size.width, 2), paint)
      ..drawRect(.fromLTWH(0, size.height - 2, size.width, 2), paint);
  }

  @override
  bool shouldRepaint(_DoubleLine old) => old.color != color;
}
