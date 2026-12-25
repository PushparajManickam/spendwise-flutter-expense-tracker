import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/categories_cubit.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_icon.dart';
import 'package:spendwise/shared/loading/watch_view.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/page_body.dart';

/// The two lists of categories, and the archived ones.
class const CategoriesPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.texts.categoriesTitle)),
    body: PageBody(
      child: WatchView<CategoriesCubit, List<Category>>(
        builder: (context, all) {
          final texts = context.texts;
          final archived = all.where((category) => category.isArchived);
          return ListView(
            padding: listPadding,
            children: [
              for (final (kind, title, add) in [
                (
                  CategoryKind.expense,
                  texts.expenseCategories,
                  texts.addExpenseCategory,
                ),
                (
                  CategoryKind.income,
                  texts.incomeCategories,
                  texts.addIncomeCategory,
                ),
              ]) ...[
                SectionTitle(title),
                Sheet(
                  children: [
                    for (final category in all)
                      if (category.kind == kind && !category.isArchived)
                        _CategoryRow(category),
                    ItemRow(
                      leading: const Padding(
                        padding: EdgeInsets.all(AppSizes.small),
                        child: Icon(Icons.add),
                      ),
                      title: add,
                      onTap: () => unawaited(
                        context.push(Routes.newCategory(kind: kind.name)),
                      ),
                    ),
                  ],
                ),
              ],
              if (archived.isNotEmpty) ...[
                SectionTitle(texts.archived),
                Sheet(
                  children: [
                    for (final category in archived) _CategoryRow(category),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class const _CategoryRow(final Category _category) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ItemRow(
    leading: CategoryIcon(_category.look),
    title: _category.name,
    subtitle: _category.isBuiltIn ? context.texts.builtInCategory : null,
    onTap: _category.isBuiltIn
        ? null
        : () => unawaited(context.push(Routes.editCategory(_category.id))),
  );
}
