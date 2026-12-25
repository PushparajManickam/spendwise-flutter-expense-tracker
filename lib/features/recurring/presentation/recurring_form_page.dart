import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/features/recurring/domain/save_recurring.dart';
import 'package:spendwise/features/recurring/presentation/recurring_form_cubit.dart';
import 'package:spendwise/features/recurring/presentation/widgets/frequency_name.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/presentation/widgets/entry_fields.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/forms/fields.dart';
import 'package:spendwise/shared/widgets/ask_before.dart';
import 'package:spendwise/shared/widgets/show_message.dart';

/// Adds or edits a recurring transaction.
class const RecurringFormPage({super.key}) extends StatelessWidget {
  Future<void> _delete(BuildContext context) async {
    final cubit = context.read<RecurringFormCubit>();
    final yes = await askBefore(
      context,
      title: context.texts.deleteTitle,
      text: context.texts.deleteRecurringText,
      action: context.texts.delete,
    );
    if (yes) await cubit.delete();
  }

  Future<void> _remind(BuildContext context, {required bool isOn}) async {
    final isShown = await context.read<RecurringFormCubit>().remind(isOn: isOn);
    if (!isShown && context.mounted) {
      showMessage(context, context.texts.notificationsOff);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<RecurringFormCubit>();
    return DraftForm<RecurringFormCubit, RecurringDraft>(
      title: cubit.isNew ? texts.newRecurring : texts.editRecurring,
      actions: (context, state) => [
        if (!cubit.isNew)
          IconButton(
            tooltip: texts.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context),
          ),
      ],
      fields: (context, state) {
        final draft = state.draft!;
        final entry = draft.entry;
        final dueNow = cubit.dueNow;
        void change(RecurringDraft Function(RecurringDraft draft) change) =>
            cubit.change(change(cubit.state.draft!));
        return [
          EntryFields(
            draft: entry,
            first: state.first!.entry,
            problems: state.problems,
            types: const [
              TransactionType.expense,
              TransactionType.income,
              TransactionType.transfer,
            ],
            onChanged: (edit) =>
                change((draft) => draft.copyWith(entry: edit(draft.entry))),
            dates: [
              ChoiceField(
                label: texts.repeats,
                value: draft.frequency,
                options: [
                  for (final frequency in Frequency.values)
                    (frequency, frequencyName(frequency, texts)),
                ],
                onChanged: (frequency) =>
                    change((draft) => draft.copyWith(frequency: frequency)),
              ),
              DateField(
                label: texts.firstDate,
                value: entry.date,
                today: cubit.today,
                error: state.problems.contains(TransactionProblem.dateTooOld)
                    ? texts.dateTooOld
                    : null,
                onChanged: (date) => change(
                  (draft) =>
                      draft.copyWith(entry: draft.entry.copyWith(date: date)),
                ),
              ),
              DateField(
                label: texts.lastDate,
                value: draft.end,
                today: cubit.today,
                error: state.problems.contains(RecurringProblem.endBeforeStart)
                    ? texts.endBeforeStart
                    : null,
                onChanged: (date) => change((draft) => draft.withEnd(date)),
                onRemoved: () => change((draft) => draft.withEnd(null)),
              ),
            ],
          ),
          if (dueNow > 0) Text(texts.createsNow(dueNow)),
          if (!cubit.isNew) Text(texts.changeCountsLater),
          if (draft.frequency != Frequency.daily)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(texts.remindMe),
              subtitle: Text(texts.remindMeHint),
              value: draft.remind,
              onChanged: (isOn) => _remind(context, isOn: isOn),
            ),
        ];
      },
    );
  }
}
