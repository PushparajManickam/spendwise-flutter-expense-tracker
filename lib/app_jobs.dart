import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/services/notifications.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/budgets/domain/budget_alerts.dart';
import 'package:spendwise/features/budgets/presentation/widgets/budget_row.dart';
import 'package:spendwise/features/recurring/domain/create_due_transactions.dart';
import 'package:spendwise/features/recurring/domain/due_reminders.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/recurring/domain/recurring_repository.dart';
import 'package:spendwise/features/recurring/presentation/widgets/frequency_name.dart';
import 'package:spendwise/features/settings/domain/settings_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/widgets/ask_before.dart';
import 'package:spendwise/shared/widgets/on_resume.dart';
import 'package:spendwise/shared/widgets/show_message.dart';

/// What the app does without a page: it creates entries that are due, plans
/// the reminders and warns about budgets.
///
/// It watches the stored data. So no page has to remember to call it.
class const AppJobs({
  required final GoRouter router,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<AppJobs> createState() => _AppJobsState();
}

class _AppJobsState extends State<AppJobs> {
  late final Notifications _notifications = context.read();
  late final CreateDueTransactions _create = context.read();
  late final Clock _now = context.read();
  final List<StreamSubscription<void>> _watching = [];

  List<RecurringItem>? _plans;
  int? _reminderMinute;

  /// The question is asked once. After "Not now" it comes at the next start.
  bool _wasAsked = false;

  @override
  void initState() {
    super.initState();
    _watching
      ..add(
        context.read<RecurringRepository>().watchAll().listen((plans) {
          _plans = plans;
          _planReminders();
          // A backup that was restored can be some days old.
          final today = CalendarDate.of(_now());
          if (plans.any((item) => _isDue(item.recurring, today))) {
            unawaited(_createDue());
          }
        }),
      )
      ..add(
        context.read<SettingsRepository>().watch().listen((settings) {
          if (settings.reminderMinute == _reminderMinute) return;
          _reminderMinute = settings.reminderMinute;
          _planReminders();
        }),
      );
    _watching.add(context.read<CheckBudgetAlerts>().watch().listen(_warn));
    // After the first picture, so the start is not slower.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        _notifications.start(() => widget.router.go(Routes.recurringPlans)),
      );
      unawaited(_createDue());
    });
  }

  @override
  void dispose() {
    for (final one in _watching) {
      unawaited(one.cancel());
    }
    super.dispose();
  }

  /// In the app and as a notification.
  void _warn(List<BudgetAlert> alerts) {
    if (!mounted) return;
    final texts = context.texts;
    final sentences = [
      for (final (:item, :threshold) in alerts)
        if (threshold == 80)
          texts.budgetNear(budgetName(item.category, texts))
        else
          texts.budgetReached(budgetName(item.category, texts)),
    ];
    showMessage(context, sentences.join('\n'));
    for (final sentence in sentences) {
      unawaited(
        _notifications.show((
          kind: NoticeKind.budget,
          group: texts.noticesBudgets,
          title: texts.budget,
          text: sentence,
        )),
      );
    }
  }

  void _onResume() {
    unawaited(_createDue());
    // The phone may be in another time zone now.
    _planReminders();
  }

  Future<void> _createDue() async {
    final result = await _create();
    if (!mounted) return;
    switch (result) {
      case Err(:final failure):
        showMessage(context, failureText(failure, context.texts));
      case Ok(value: final waiting) when waiting > 0 && !_wasAsked:
        _wasAsked = true;
        final page = widget.router.configuration.navigatorKey.currentContext;
        if (page == null || !page.mounted) return;
        final yes = await askBefore(
          page,
          title: context.texts.manyDueTitle(waiting),
          text: context.texts.manyDueText(formatDate(.of(_now()))),
          action: context.texts.createThem,
          isDanger: false,
        );
        if (!yes) return;
        final created = await _create(isConfirmed: true);
        if (created case Err(:final failure) when mounted) {
          showMessage(context, failureText(failure, context.texts));
        }
      case Ok():
        break;
    }
  }

  void _planReminders() {
    final plans = _plans;
    final minute = _reminderMinute;
    if (plans == null || minute == null || !mounted) return;
    final texts = context.texts;
    unawaited(
      _notifications.planReminders([
        for (final (:at, :payment) in dueReminders(
          plans,
          now: _now(),
          minute: minute,
        ))
          (
            at: at,
            notice: (
              kind: NoticeKind.payment,
              group: texts.noticesPayments,
              title: recurringName(payment.item, texts),
              text: texts.dueTomorrow(formatDate(payment.dueOn)),
            ),
          ),
      ]),
    );
  }

  static bool _isDue(RecurringTransaction plan, CalendarDate today) =>
      switch (plan.nextDue) {
        final due? => due <= today,
        null => false,
      };

  @override
  Widget build(BuildContext context) =>
      OnResume(onResume: _onResume, child: widget.child);
}
