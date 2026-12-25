/// The addresses of all pages. A page gets an id and never a whole object, so
/// it always shows what is stored.
abstract final class Routes {
  static const home = '/home';
  static const transactions = '/transactions';
  static const plan = '/plan';
  static const recurringPlans = '/plan?show=recurring';
  static const goals = '/plan?show=goals';
  static const reports = '/reports';
  static const accounts = '/accounts';
  static const settings = '/settings';
  static const categories = '/settings/categories';
  static const security = '/settings/security';
  static const backup = '/settings/backup';
  static const import = '/settings/backup/import';

  static String newTransaction({String? account}) =>
      _with('/transactions/new', {'account': account});
  static String transaction(String id) => '/transactions/$id';

  /// The list with filters. Dates are written like 2026-07-28, and [until] is
  /// the day after the last one.
  static String filteredTransactions({
    String? account,
    String? category,
    String? from,
    String? until,
  }) => _with(transactions, {
    'account': account,
    'category': category,
    'from': from,
    'until': until,
  });

  static const newAccount = '/accounts/new';
  static String account(String id) => '/accounts/$id';
  static String editAccount(String id) => '/accounts/$id/edit';
  static String correctBalance(String id) => '/accounts/$id/correct';

  static const newBudget = '/plan/budgets/new';
  static String budget(String id) => '/plan/budgets/$id';
  static String editBudget(String id) => '/plan/budgets/$id/edit';
  static const newGoal = '/plan/goals/new';
  static String goal(String id) => '/plan/goals/$id';
  static String editGoal(String id) => '/plan/goals/$id/edit';
  static String contribute(String id) => '/plan/goals/$id/add';
  static const newRecurring = '/plan/recurring/new';
  static String recurring(String id) => '/plan/recurring/$id';

  static String newCategory({String? kind}) =>
      _with('/settings/categories/new', {'kind': kind});
  static String editCategory(String id) => '/settings/categories/$id/edit';

  static String _with(String path, Map<String, String?> query) {
    final given = {
      for (final MapEntry(:key, :value) in query.entries) key: ?value,
    };
    return Uri(
      path: path,
      queryParameters: given.isEmpty ? null : given,
    ).toString();
  }
}
