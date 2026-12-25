import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/core/routing/routes.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/backup/domain/backup_repository.dart';
import 'package:spendwise/features/backup/presentation/backup_cubit.dart';
import 'package:spendwise/features/backup/presentation/widgets/password_dialogs.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';
import 'package:spendwise/shared/widgets/busy_bar.dart';
import 'package:spendwise/shared/widgets/choice_sheet.dart';
import 'package:spendwise/shared/widgets/choose_dates.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/show_message.dart';

/// Backup, restore, export and import.
class const BackupPage({
  required final CalendarDate Function() today,
  super.key,
}) extends StatelessWidget {
  Future<void> _save(BuildContext context) async {
    final cubit = context.read<BackupCubit>();
    final texts = context.texts;
    final answer = await choosePassword(context);
    if (answer == null) return;
    final result = await cubit.save(password: answer.password);
    if (!context.mounted) return;
    _report(context, result, done: texts.backupSaved);
  }

  Future<void> _restore(BuildContext context) async {
    final cubit = context.read<BackupCubit>();
    final chosen = await cubit.choose();
    if (!context.mounted) return;
    switch (chosen) {
      case Err(:final failure):
        showMessage(context, failureText(failure, context.texts));
      case Ok(value: null):
        break;
      case Ok(value: final file?):
        await _restoreFrom(context, cubit, file);
        await cubit.discard(file);
    }
  }

  Future<void> _restoreFrom(
    BuildContext context,
    BackupCubit cubit,
    File file,
  ) async {
    var opened = await cubit.open(file);
    while (true) {
      if (opened case Err(
        failure: BadFile(
          problem: final problem &&
              (FileProblem.passwordNeeded || FileProblem.wrongPassword),
        ),
      )) {
        if (!context.mounted) return;
        final password = await askPassword(
          context,
          isWrong: problem == FileProblem.wrongPassword,
        );
        if (password == null) return;
        opened = await cubit.open(file, password: password);
      } else {
        break;
      }
    }
    if (!context.mounted) return;
    switch (opened) {
      case Err(:final failure):
        showMessage(context, failureText(failure, context.texts));
      case Ok(value: final backup):
        final now = await cubit.current();
        if (!context.mounted) return;
        final yes = await showDialog<bool>(
          context: context,
          builder: (_) => _Compare(backup: backup, now: now),
        );
        if (yes != true) return;
        final result = await cubit.restore(backup);
        if (!context.mounted) return;
        showMessage(context, switch (result) {
          Ok() => context.texts.restored,
          Err(:final failure) => failureText(failure, context.texts),
        });
    }
  }

  Future<void> _export(BuildContext context) async {
    final cubit = context.read<BackupCubit>();
    final texts = context.texts;
    final isAll = await showChoices<bool>(
      context,
      title: texts.exportTitle,
      empty: '',
      rows: (close) => [
        ItemRow(title: texts.exportAll, onTap: () => close(true)),
        ItemRow(title: texts.exportDates, onTap: () => close(false)),
      ],
    );
    if (isAll == null || !context.mounted) return;
    DateRange? dates;
    if (!isAll) {
      dates = await chooseDates(context, current: null, today: today());
      if (dates == null) return;
    }
    final result = await cubit.export(dates);
    if (!context.mounted) return;
    _report(context, result, done: texts.exported);
  }

  void _report(
    BuildContext context,
    Result<bool> result, {
    required String done,
  }) {
    switch (result) {
      case Ok(value: true):
        showMessage(context, done);
      case Ok():
        break; // The user gave up.
      case Err(:final failure):
        showMessage(context, failureText(failure, context.texts));
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return BlocBuilder<BackupCubit, BackupState>(
      builder: (context, state) {
        VoidCallback? unlessBusy(Future<void> Function(BuildContext) action) =>
            state.isBusy ? null : () => unawaited(action(context));
        return Scaffold(
          appBar: AppBar(
            title: Text(texts.backupTitle),
            bottom: BusyBar(isBusy: state.isBusy),
          ),
          body: PageBody(
            child: ListView(
              children: [
                SectionTitle(texts.backup),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.page,
                  ),
                  child: Text(switch (state.last) {
                    final last? => texts.lastBackup(
                      formatDate(CalendarDate.of(last)),
                    ),
                    null => texts.noBackup,
                  }),
                ),
                ItemRow(
                  leading: const Icon(Icons.save_alt),
                  title: texts.backupSave,
                  subtitle: texts.backupSaveHint,
                  subtitleLines: null,
                  onTap: unlessBusy(_save),
                ),
                ItemRow(
                  leading: const Icon(Icons.settings_backup_restore),
                  title: texts.backupRestore,
                  subtitle: texts.backupRestoreHint,
                  subtitleLines: null,
                  onTap: unlessBusy(_restore),
                ),
                SectionTitle(texts.spreadsheet),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.page,
                  ),
                  child: Text(texts.spreadsheetText),
                ),
                ItemRow(
                  leading: const Icon(Icons.table_view_outlined),
                  title: texts.exportTitle,
                  subtitle: texts.exportHint,
                  subtitleLines: null,
                  onTap: unlessBusy(_export),
                ),
                ItemRow(
                  leading: const Icon(Icons.playlist_add),
                  title: texts.importTitle,
                  subtitle: texts.importHint,
                  subtitleLines: null,
                  onTap: unlessBusy(
                    (context) async => await context.push(Routes.import),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Both sets of data side by side, before one replaces the other.
class const _Compare({
  required final OpenedBackup backup,
  required final DataSummary now,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    String describe(DataSummary data) => switch (data) {
      (:final entries, :final first?, :final last?) => texts.dataSummary(
        entries,
        formatDate(first),
        formatDate(last),
      ),
      _ => texts.dataEmpty,
    };
    return AlertDialog(
      scrollable: true,
      title: Text(texts.restoreAsk),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSizes.small,
        children: [
          Text(
            texts.inBackup(
              formatDate(CalendarDate.of(backup.madeAt.toLocal())),
            ),
            style: context.textStyles.titleSmall,
          ),
          Text(describe(backup.summary)),
          Text(texts.onPhone, style: context.textStyles.titleSmall),
          Text(describe(now)),
          const SizedBox(height: AppSizes.small),
          Text(texts.restoreText),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(texts.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.scheme.error,
            foregroundColor: context.scheme.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(texts.restoreAction),
        ),
      ],
    );
  }
}
