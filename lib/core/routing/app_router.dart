import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/routing/app_frame.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/presentation/account_form_cubit.dart';
import 'package:spendwise/features/accounts/presentation/account_form_page.dart';
import 'package:spendwise/features/accounts/presentation/account_history_cubit.dart';
import 'package:spendwise/features/accounts/presentation/account_history_page.dart';
import 'package:spendwise/features/accounts/presentation/accounts_cubit.dart';
import 'package:spendwise/features/accounts/presentation/accounts_page.dart';
import 'package:spendwise/features/accounts/presentation/correct_balance_cubit.dart';
import 'package:spendwise/features/accounts/presentation/correct_balance_page.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/categories_cubit.dart';
import 'package:spendwise/features/categories/presentation/categories_page.dart';
import 'package:spendwise/features/categories/presentation/category_form_cubit.dart';
import 'package:spendwise/features/categories/presentation/category_form_page.dart';
import 'package:spendwise/features/dashboard/presentation/dashboard_cubit.dart';
import 'package:spendwise/features/dashboard/presentation/dashboard_page.dart';
import 'package:spendwise/features/plan/presentation/plan_page.dart';
import 'package:spendwise/features/recurring/presentation/recurring_cubit.dart';
import 'package:spendwise/features/recurring/presentation/recurring_form_cubit.dart';
import 'package:spendwise/features/recurring/presentation/recurring_form_page.dart';
import 'package:spendwise/features/recurring/presentation/widgets/recurring_view.dart';
import 'package:spendwise/features/settings/presentation/settings_page.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/presentation/transaction_form_cubit.dart';
import 'package:spendwise/features/transactions/presentation/transaction_form_page.dart';
import 'package:spendwise/features/transactions/presentation/transactions_bloc.dart';
import 'package:spendwise/features/transactions/presentation/transactions_page.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/widgets/message_view.dart';

/// The route table. This is the only file in `core/` that knows features.
GoRouter createRouter({String start = Routes.home}) => GoRouter(
  initialLocation: start,
  errorBuilder: (context, _) => Scaffold(
    body: MessageView(
      title: context.texts.pageNotFoundTitle,
      text: context.texts.pageNotFoundText,
      action: context.texts.goHome,
      onAction: () => context.go(Routes.home),
      isProblem: true,
    ),
  ),
  routes: [
    GoRoute(path: '/', redirect: (_, _) => Routes.home),
    StatefulShellRoute.indexedStack(
      builder: (_, _, tabs) => AppFrame(tabs),
      branches: [
        _tab(
          Routes.home,
          (context, _) => BlocProvider(
            create: (_) => DashboardCubit(context.read()),
            child: const DashboardPage(),
          ),
        ),
        _tab(
          Routes.transactions,
          (context, state) => BlocProvider(
            create: (_) => TransactionsBloc(context.read()),
            child: TransactionsPage(
              filter: _filterOf(state.uri.queryParameters),
              today: () => _today(context),
            ),
          ),
        ),
        _tab(
          Routes.plan,
          (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => RecurringCubit(context.read(), context.read()),
              ),
            ],
            child: Builder(
              builder: (context) => PlanPage(
                first: switch (state.uri.queryParameters['show']) {
                  'recurring' => 1,
                  'goals' => 2,
                  _ => 0,
                },
                budgets: const SizedBox(),
                recurring: const RecurringView(),
                goals: const SizedBox(),
                onResume: () => context.read<RecurringCubit>().follow(),
              ),
            ),
          ),
        ),
        _tab(
          Routes.accounts,
          (context, _) => BlocProvider(
            create: (_) => AccountsCubit(context.read()),
            child: const AccountsPage(),
          ),
        ),
      ],
    ),
    // These lie over the tabs.
    _transactionForm('/transactions/new'),
    _transactionForm('/transactions/:id'),
    _accountForm(Routes.newAccount),
    GoRoute(
      path: '/accounts/:id',
      builder: (context, state) => BlocProvider(
        create: (_) =>
            AccountHistoryCubit(context.read(), state.pathParameters['id']!),
        child: const AccountHistoryPage(),
      ),
    ),
    _accountForm('/accounts/:id/edit'),
    GoRoute(
      path: '/accounts/:id/correct',
      builder: (context, state) => BlocProvider(
        create: (_) => CorrectBalanceCubit(
          context.read(),
          context.read(),
          state.pathParameters['id']!,
        ),
        child: const CorrectBalancePage(),
      ),
    ),
    _recurringForm(Routes.newRecurring),
    _recurringForm('/plan/recurring/:id'),
    GoRoute(
      path: Routes.settings,
      builder: (context, _) => SettingsPage(today: () => _today(context)),
    ),
    GoRoute(
      path: Routes.categories,
      builder: (context, _) => BlocProvider(
        create: (_) => CategoriesCubit(context.read()),
        child: const CategoriesPage(),
      ),
    ),
    _categoryForm('/settings/categories/new'),
    _categoryForm('/settings/categories/:id/edit'),
  ],
);

StatefulShellBranch _tab(String path, GoRouterWidgetBuilder builder) =>
    StatefulShellBranch(
      routes: [GoRoute(path: path, builder: builder)],
    );

GoRoute _transactionForm(String path) => GoRoute(
  path: path,
  builder: (context, state) => BlocProvider(
    create: (_) => TransactionFormCubit(
      context.read(),
      context.read(),
      context.read(),
      context.read(),
      context.read(),
      id: state.pathParameters['id'],
      accountId: state.uri.queryParameters['account'],
    ),
    child: const TransactionFormPage(),
  ),
);

GoRoute _accountForm(String path) => GoRoute(
  path: path,
  builder: (context, state) => BlocProvider(
    create: (_) => AccountFormCubit(
      context.read(),
      context.read(),
      context.read(),
      state.pathParameters['id'],
    ),
    child: const AccountFormPage(),
  ),
);

GoRoute _categoryForm(String path) => GoRoute(
  path: path,
  builder: (context, state) => BlocProvider(
    create: (_) => CategoryFormCubit(
      context.read(),
      context.read(),
      context.read(),
      id: state.pathParameters['id'],
      newKind: state.uri.queryParameters['kind'] == CategoryKind.income.name
          ? CategoryKind.income
          : CategoryKind.expense,
    ),
    child: const CategoryFormPage(),
  ),
);

GoRoute _recurringForm(String path) => GoRoute(
  path: path,
  builder: (context, state) => BlocProvider(
    create: (_) => RecurringFormCubit(
      context.read(),
      context.read(),
      context.read(),
      context.read(),
      context.read(),
      context.read(),
      state.pathParameters['id'],
    ),
    child: const RecurringFormPage(),
  ),
);

CalendarDate _today(BuildContext context) =>
    CalendarDate.of(context.read<Clock>()());

/// The filters in the address. A day that does not exist is left out.
TransactionFilter _filterOf(Map<String, String> query) {
  final from = CalendarDate.tryParse(query['from'] ?? '');
  final until = CalendarDate.tryParse(query['until'] ?? '');
  return TransactionFilter(
    accountId: query['account'],
    categoryId: query['category'],
    dates: from != null && until != null && from < until
        ? (from: from, until: until)
        : null,
  );
}
