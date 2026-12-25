import 'package:spendwise/features/reports/domain/report.dart';
import 'package:spendwise/features/reports/domain/report_calendar.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/models/date_range.dart';

/// One report. It starts with the current month.
class ReportsCubit(final ReportRepository _repository)
    extends WatchCubit<Report> {
  ReportRequest _request = (period: ReportPeriod.month, dates: null);

  @override
  Stream<Report> open() => _repository.watch(_request);

  /// Another size, around the days on the screen. From the current period one
  /// comes to the current one again.
  void show(ReportPeriod period) {
    if (state case Ready(:final value)) {
      _open(period, value.isRunning ? null : value.dates);
    }
  }

  void showDates(DateRange dates) => _open(ReportPeriod.custom, dates);

  void back() => _move(isBack: true);

  void forward() => _move(isBack: false);

  void _move({required bool isBack}) {
    if (state case Ready(:final value)) {
      if (!(isBack ? value.hasEarlier : value.hasLater)) return;
      final Report(:calendar, :period, :dates, :today) = value;
      final next = isBack
          ? calendar.before(dates, period)
          : calendar.after(dates, period);
      final isCurrent = next.from <= today && today < next.until;
      _open(period, isCurrent && period != ReportPeriod.custom ? null : next);
    }
  }

  void _open(ReportPeriod period, DateRange? dates) {
    _request = (period: period, dates: dates);
    follow();
  }
}
