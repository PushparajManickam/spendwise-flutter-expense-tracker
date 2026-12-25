import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/categories_cubit.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_field.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/widgets/filter_button.dart';

/// Filters a list by category. All are offered, archived ones too.
class const CategoryFilter({
  required final String? selectedId,
  required final ValueChanged<String?> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => CategoriesCubit(context.read()),
    child: BlocBuilder<CategoriesCubit, Load<List<Category>>>(
      builder: (context, state) {
        final all = switch (state) {
          Ready(:final value) => value,
          _ => const <Category>[],
        };
        return FilterButton(
          label: context.texts.category,
          value: selectedId == null
              ? null
              : all
                        .where((category) => category.id == selectedId)
                        .firstOrNull
                        ?.name ??
                    context.texts.category,
          onRemove: () => onChanged(null),
          onTap: () async {
            final id = await showCategories(context, categories: all);
            if (id != null) onChanged(id);
          },
        );
      },
    ),
  );
}
