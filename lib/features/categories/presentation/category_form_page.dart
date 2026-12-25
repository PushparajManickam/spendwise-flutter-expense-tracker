import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/core/theme/category_colors.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/save_category.dart';
import 'package:spendwise/features/categories/presentation/category_form_cubit.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_icon.dart';
import 'package:spendwise/shared/forms/archive_buttons.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/forms/fields.dart';

/// Adds or edits a category.
class const CategoryFormPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<CategoryFormCubit>();
    return DraftForm<CategoryFormCubit, CategoryDraft>(
      title: cubit.isNew ? texts.newCategory : texts.editCategory,
      fields: (context, state) {
        final draft = state.draft!;
        return [
          Text(
            draft.kind == CategoryKind.expense
                ? texts.expenseCategoryHint
                : texts.incomeCategoryHint,
          ),
          NameField(
            first: state.first!.name,
            error: nameError(state, texts),
            onChanged: (name) =>
                cubit.change(cubit.state.draft!.copyWith(name: name)),
          ),
          _Options(
            title: texts.color,
            children: [
              for (final color in categoryColors.keys)
                _Option(
                  label: colorName(color, texts),
                  isSelected: color == draft.color,
                  onTap: () => cubit.change(draft.copyWith(color: color)),
                  child: CircleAvatar(
                    backgroundColor: categoryColor(
                      color,
                      context.scheme.brightness,
                    ),
                    foregroundColor: context.scheme.surfaceContainerLowest,
                    child: color == draft.color
                        ? const Icon(Icons.check)
                        : null,
                  ),
                ),
            ],
          ),
          _Options(
            title: texts.icon,
            children: [
              for (final icon in categoryIcons.keys)
                if (icon != 'scale')
                  _Option(
                    label: iconName(icon, texts),
                    isSelected: icon == draft.icon,
                    onTap: () => cubit.change(draft.copyWith(icon: icon)),
                    child: icon == draft.icon
                        ? CategoryIcon((
                            name: draft.name,
                            icon: icon,
                            color: draft.color,
                          ))
                        : SizedBox.square(
                            dimension: 40,
                            child: Icon(categoryIcons[icon]),
                          ),
                  ),
            ],
          ),
          if (!cubit.isNew)
            ArchiveButtons(
              isArchived: cubit.isArchived,
              hint: texts.archiveCategoryHint,
              usedBy: cubit.usedBy,
              onToggle: cubit.toggleArchived,
              deleteText: texts.deleteCategoryText(state.first!.name),
              onDelete: cubit.canDelete ? cubit.delete : null,
            ),
        ];
      },
    );
  }
}

class const _Options({
  required final String title,
  required final List<Widget> children,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSizes.small,
    children: [
      Text(title, style: context.textStyles.titleSmall),
      Wrap(spacing: AppSizes.small, children: children),
    ],
  );
}

/// One picture to choose. It has a name for screen readers.
class const _Option({
  required final String label,
  required final bool isSelected,
  required final VoidCallback onTap,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: isSelected,
    label: label,
    child: InkResponse(
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(4), child: child),
    ),
  );
}
