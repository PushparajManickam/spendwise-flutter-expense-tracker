import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';

/// One row of a list: a sign, a name, and an amount at the end.
///
/// With large text there is no room for both in one line. Then the amount
/// stands below the name.
class const ItemRow({
  required final String title,
  final String? subtitle,

  /// Two lines are enough for a note. Null shows everything.
  final int? subtitleLines = 2,
  final Widget? leading,
  final Widget? trailing,

  /// Below everything, for example a bar.
  final Widget? below,
  final VoidCallback? onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final styles = context.textStyles;
    final isLarge = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final names = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: styles.bodyLarge),
        if (subtitle case final subtitle?)
          Text(
            subtitle,
            maxLines: subtitleLines,
            overflow: subtitleLines == null ? null : TextOverflow.ellipsis,
            style: styles.bodyMedium?.copyWith(
              color: context.scheme.onSurfaceVariant,
            ),
          ),
        if (isLarge) ?trailing,
      ],
    );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSizes.medium,
                vertical: AppSizes.small,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSizes.small,
                children: [
                  Row(
                    spacing: AppSizes.medium,
                    children: [
                      ?leading,
                      Expanded(child: names),
                      if (!isLarge && trailing != null)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: trailing,
                        ),
                    ],
                  ),
                  ?below,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
