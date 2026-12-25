import 'package:spendwise/features/dashboard/domain/dashboard.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/models/year_month.dart';

/// The figures of one month.
class DashboardCubit(final DashboardRepository _repository)
    extends WatchCubit<DashboardData> {
  /// Null is the current month. It moves on by itself.
  YearMonth? _month;

  @override
  Stream<DashboardData> open() => _repository.watch(month: _month);

  /// One month back or forward.
  void move(int months) {
    if (state case Ready(:final value)) {
      final month = value.month.addMonths(months);
      if (month < value.firstMonth || value.currentMonth < month) return;
      _month = month == value.currentMonth ? null : month;
      follow();
    }
  }
}
