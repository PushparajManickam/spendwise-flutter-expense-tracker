import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';

/// The name of a period between two arrows. An arrow without a callback
/// cannot be used.
class const PeriodSwitcher({
  required final String title,
  required final String backText,
  required final String forwardText,
  required final VoidCallback? onBack,
  required final VoidCallback? onForward,
  final String? subtitle,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSizes.small),
    child: Row(
      children: [
        IconButton(
          tooltip: backText,
          icon: const Icon(Icons.chevron_left),
          onPressed: onBack,
        ),
        Expanded(
          child: Semantics(
            header: true,
            liveRegion: true,
            child: Column(
              children: [
                Text(
                  title,
                  style: context.textStyles.titleMedium,
                  textAlign: TextAlign.center,
                ),
                if (subtitle case final subtitle?)
                  Text(subtitle, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: forwardText,
          icon: const Icon(Icons.chevron_right),
          onPressed: onForward,
        ),
      ],
    ),
  );
}
