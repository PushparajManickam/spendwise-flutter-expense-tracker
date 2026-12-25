import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';

/// One filter of a list. While it is active, it shows its value and can be
/// removed.
class const FilterButton({
  required final String label,
  required final String? value,
  required final VoidCallback onTap,
  required final VoidCallback onRemove,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => InputChip(
    label: Text(value ?? label),
    selected: value != null,
    showCheckmark: false,
    onPressed: onTap,
    onDeleted: value == null ? null : onRemove,
    deleteButtonTooltipMessage: context.texts.removeFilter(label),
  );
}
