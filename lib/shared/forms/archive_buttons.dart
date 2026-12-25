import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/shared/models/used_by.dart';
import 'package:spendwise/shared/widgets/ask_before.dart';

/// The end of a form for something that entries can use: archive it, or
/// delete it as long as nothing uses it.
class const ArchiveButtons({
  required final bool isArchived,
  required final String hint,

  required final VoidCallback onToggle,
  required final String deleteText,

  /// Null when it is in use.
  required final VoidCallback? onDelete,

  /// What still needs it. Then it cannot be archived.
  final List<UsedBy> usedBy = const [],
  super.key,
}) extends StatelessWidget {
  Future<void> _delete(BuildContext context) async {
    final yes = await askBefore(
      context,
      title: context.texts.deleteTitle,
      text: deleteText,
      action: context.texts.delete,
    );
    if (yes) onDelete!();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSizes.small,
    children: [
      const Divider(height: AppSizes.large),
      Text(hint),
      if (!isArchived && usedBy.isNotEmpty)
        Text(
          context.texts.stillNeeded(
            [
              for (final (:kind, :name) in usedBy)
                switch (kind) {
                  UserKind.budget => context.texts.usedByBudget(name!),
                  UserKind.recurring => context.texts.usedByRecurring(
                    name ?? context.texts.transfer,
                  ),
                  UserKind.goal => context.texts.usedByGoal(name!),
                },
            ].join(', '),
          ),
        ),
      Wrap(
        spacing: AppSizes.small,
        runSpacing: AppSizes.small,
        children: [
          OutlinedButton(
            onPressed: isArchived || usedBy.isEmpty ? onToggle : null,
            child: Text(
              isArchived ? context.texts.bringBack : context.texts.archive,
            ),
          ),
          if (onDelete != null)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: context.scheme.error,
              ),
              onPressed: () => _delete(context),
              child: Text(context.texts.delete),
            ),
        ],
      ),
    ],
  );
}
