import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/features/budgets/domain/budget.dart';
import 'package:spendwise/features/budgets/domain/budget_repository.dart';

/// The threshold is 80 or 100.
typedef BudgetAlert = ({BudgetItem item, int threshold});

/// Watches the current month and gives each warning once. A change in an
/// older month warns nobody.
final class const CheckBudgetAlerts(final BudgetRepository _repository) {
  /// What is new after a change. One purchase can concern two budgets.
  Stream<List<BudgetAlert>> watch() => _repository
      .watchCurrent()
      .asyncMap(call)
      .where((alerts) => alerts.isNotEmpty);

  Future<List<BudgetAlert>> call(BudgetMonth month) async => [
    for (final item in month.items)
      if (_threshold(item.status.level) case final threshold?)
        if (await _repository.recordAlert(
              item.budget.id,
              month.month,
              threshold,
            )
            case Ok(value: true))
          (item: item, threshold: threshold),
  ];

  int? _threshold(BudgetLevel level) => switch (level) {
    BudgetLevel.fine => null,
    BudgetLevel.near => 80,
    BudgetLevel.reached || BudgetLevel.over => 100,
  };
}
