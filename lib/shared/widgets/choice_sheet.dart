import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';

/// A list that comes up from the bottom. Null means that nothing was chosen.
Future<T?> showChoices<T>(
  BuildContext context, {
  required String title,
  required String empty,
  required List<Widget> Function(void Function(T value) close) rows,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  useRootNavigator: true,
  showDragHandle: true,
  builder: (context) {
    final children = rows((value) => Navigator.pop(context, value));
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.only(bottom: AppSizes.large),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.medium,
            0,
            AppSizes.medium,
            AppSizes.small,
          ),
          child: Semantics(
            header: true,
            child: Text(title, style: context.textStyles.titleMedium),
          ),
        ),
        if (children.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSizes.medium),
            child: Text(empty),
          ),
        ...children,
      ],
    );
  },
);
