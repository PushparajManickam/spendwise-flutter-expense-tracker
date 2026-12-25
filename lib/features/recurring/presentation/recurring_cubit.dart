import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/recurring/domain/recurring_repository.dart';
import 'package:spendwise/shared/loading/watch_cubit.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

typedef RecurringOverview = ({
  List<UpcomingPayment> comingUp,
  List<RecurringItem> all,
});

/// All recurring transactions, and what they create in the next 30 days.
class RecurringCubit(final RecurringRepository _repository, final Clock _now)
    extends WatchCubit<RecurringOverview> {
  @override
  Stream<RecurringOverview> open() => _repository.watchAll().map(
    (all) =>
        (comingUp: comingUp(all, today: CalendarDate.of(_now())), all: all),
  );
}
