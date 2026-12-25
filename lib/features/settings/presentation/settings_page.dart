import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/constants/app_version.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/backup/domain/erase_all_data.dart';
import 'package:spendwise/features/settings/domain/app_settings.dart';
import 'package:spendwise/features/settings/presentation/settings_cubit.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/year_month.dart';
import 'package:spendwise/shared/widgets/ask_before.dart';
import 'package:spendwise/shared/widgets/choice_sheet.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/show_message.dart';

class const SettingsPage({
  /// The day on the clock.
  required final CalendarDate Function() today,

  /// After all data is gone.
  required final Future<void> Function() onErased,
  super.key,
}) extends StatelessWidget {
  /// Explains the change first, because it regroups every month.
  Future<void> _chooseMonthStart(
    BuildContext context,
    AppSettings settings,
  ) async {
    final texts = context.texts;
    final cubit = context.read<SettingsCubit>();
    final day = await showChoices<int>(
      context,
      title: texts.monthStart,
      empty: '',
      rows: (close) => [
        for (var day = 1; day <= 28; day++)
          ItemRow(
            title: '$day',
            trailing: day == settings.monthStartDay
                ? const Icon(Icons.check)
                : null,
            onTap: () => close(day),
          ),
      ],
    );
    if (day == null || day == settings.monthStartDay || !context.mounted) {
      return;
    }
    final month = YearMonth.containing(today(), startDay: day);
    final yes = await askBefore(
      context,
      title: texts.regroupTitle(day),
      text: texts.regroupText(formatRange(month.range(startDay: day), texts)),
      action: texts.regroup,
      isDanger: false,
    );
    if (yes) await cubit.change(settings.copyWith(monthStartDay: day));
  }

  Future<void> _chooseWeekStart(
    BuildContext context,
    AppSettings settings,
  ) async {
    final cubit = context.read<SettingsCubit>();
    final day = await showChoices<int>(
      context,
      title: context.texts.weekStart,
      empty: '',
      rows: (close) => [
        for (var day = 1; day <= 7; day++)
          ItemRow(
            title: formatWeekday(day),
            trailing: day == settings.weekStartDay
                ? const Icon(Icons.check)
                : null,
            onTap: () => close(day),
          ),
      ],
    );
    if (day != null) await cubit.change(settings.copyWith(weekStartDay: day));
  }

  Future<void> _chooseReminderTime(
    BuildContext context,
    AppSettings settings,
  ) async {
    final cubit = context.read<SettingsCubit>();
    final time = await showTimePicker(
      context: context,
      initialTime: _timeOf(settings.reminderMinute),
    );
    if (time == null) return;
    await cubit.change(
      settings.copyWith(reminderMinute: time.hour * 60 + time.minute),
    );
  }

  Future<void> _erase(BuildContext context) async {
    final texts = context.texts;
    final erase = context.read<EraseAllData>();
    final router = GoRouter.of(context);
    final yes = await askBefore(
      context,
      title: texts.eraseTitle,
      text: texts.eraseText,
      action: texts.eraseAction,
      instead: (
        texts.saveBackupFirst,
        () => unawaited(router.push(Routes.backup)),
      ),
    );
    if (!yes) return;
    final result = await erase();
    await onErased();
    if (!context.mounted) return;
    showMessage(context, switch (result) {
      Ok() => texts.erased,
      Err(:final failure) => failureText(failure, texts),
    });
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return BlocConsumer<SettingsCubit, SettingsState>(
      listener: (context, state) {
        if (state.failure case final failure?) {
          showMessage(context, failureText(failure, texts));
        }
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(texts.settingsTitle)),
        body: Align(
          alignment: AlignmentDirectional.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: ListView(
              padding: listPadding,
              children: [
                SectionTitle(texts.themeTitle),
                RadioGroup(
                  groupValue: state.settings.theme,
                  onChanged: (theme) => context.read<SettingsCubit>().change(
                    state.settings.copyWith(theme: theme),
                  ),
                  child: Column(
                    children: [
                      for (final (theme, label) in [
                        (ThemeChoice.system, texts.themeSystem),
                        (ThemeChoice.light, texts.themeLight),
                        (ThemeChoice.dark, texts.themeDark),
                      ])
                        RadioListTile(value: theme, title: Text(label)),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.medium),
                const Divider(),
                ItemRow(
                  leading: const Icon(Icons.category_outlined),
                  title: texts.categoriesTitle,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => unawaited(context.push(Routes.categories)),
                ),
                ItemRow(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: texts.monthStart,
                  subtitle: texts.monthStartHint,
                  trailing: Text('${state.settings.monthStartDay}'),
                  onTap: () => _chooseMonthStart(context, state.settings),
                ),
                ItemRow(
                  leading: const Icon(Icons.view_week_outlined),
                  title: texts.weekStart,
                  subtitle: texts.weekStartHint,
                  trailing: Text(formatWeekday(state.settings.weekStartDay)),
                  onTap: () => _chooseWeekStart(context, state.settings),
                ),
                ItemRow(
                  leading: const Icon(Icons.notifications_outlined),
                  title: texts.reminderTime,
                  subtitle: texts.reminderTimeHint,
                  trailing: Text(
                    _timeOf(state.settings.reminderMinute).format(context),
                  ),
                  onTap: () => _chooseReminderTime(context, state.settings),
                ),
                const Divider(),
                ItemRow(
                  leading: const Icon(Icons.lock_outline),
                  title: texts.securityTitle,
                  subtitle: texts.securityHint,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => unawaited(context.push(Routes.security)),
                ),
                ItemRow(
                  leading: const Icon(Icons.save_outlined),
                  title: texts.backupTitle,
                  subtitle: texts.backupHint,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => unawaited(context.push(Routes.backup)),
                ),
                ItemRow(
                  leading: const Icon(Icons.delete_forever_outlined),
                  title: texts.eraseData,
                  subtitle: texts.eraseHint,
                  onTap: () => _erase(context),
                ),
                const Divider(),
                ItemRow(
                  leading: const Icon(Icons.info_outline),
                  title: texts.aboutTitle,
                  subtitle: texts.aboutHint,
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: texts.appName,
                    applicationVersion: appVersion,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

TimeOfDay _timeOf(int minute) =>
    TimeOfDay(hour: minute ~/ 60, minute: minute % 60);
