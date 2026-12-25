import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/categories_cubit.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_icon.dart';
import 'package:spendwise/shared/forms/fields.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/widgets/choice_sheet.dart';
import 'package:spendwise/shared/widgets/item_row.dart';

/// Shows the chosen category and opens the list of one kind.
class const CategoryField({
  required final CategoryKind kind,
  required final String? selectedId,
  required final ValueChanged<String> onChanged,
  final String? error,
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
        final selected = all
            .where((category) => category.id == selectedId)
            .firstOrNull;
        return PickField(
          label: context.texts.category,
          value: selected?.name,
          leading: selected == null ? null : CategoryIcon(selected.look),
          error: error,
          onTap: () => unawaited(_choose(context, all)),
        );
      },
    ),
  );

  Future<void> _choose(BuildContext context, List<Category> all) async {
    final router = GoRouter.of(context);
    final id = await showCategories(
      context,
      categories: [
        for (final category in all)
          if (category.kind == kind &&
              !category.isArchived &&
              !category.isBuiltIn)
            category,
      ],
      canManage: true,
    );
    if (id == _manage) {
      unawaited(router.push(Routes.categories));
    } else if (id != null) {
      onChanged(id);
    }
  }
}

const _manage = '';

/// The list of [categories]. Gives back the id of the chosen one.
Future<String?> showCategories(
  BuildContext context, {
  required List<Category> categories,
  bool canManage = false,
}) => showChoices(
  context,
  title: context.texts.category,
  empty: context.texts.noCategories,
  rows: (close) => [
    for (final category in categories)
      ItemRow(
        leading: CategoryIcon(category.look),
        title: category.name,
        onTap: () => close(category.id),
      ),
    // This is where people notice that a category is missing.
    if (canManage)
      ItemRow(
        leading: const Icon(Icons.tune),
        title: context.texts.manageCategories,
        onTap: () => close(_manage),
      ),
  ],
);
