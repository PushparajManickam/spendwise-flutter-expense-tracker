import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_icon.dart';

/// The icon of the category. A transfer has none, so it gets two arrows.
class const EntryIcon(final CategoryLook? _look, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (_look) {
    final look? => CategoryIcon(look),
    null => CircleAvatar(
      backgroundColor: context.scheme.surfaceContainerHighest,
      foregroundColor: context.scheme.onSurface,
      child: const Icon(Icons.swap_horiz),
    ),
  };
}
