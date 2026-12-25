import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/presentation/transaction_form_cubit.dart';
import 'package:spendwise/features/transactions/presentation/widgets/entry_fields.dart';
import 'package:spendwise/features/transactions/presentation/widgets/photos_field.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/forms/fields.dart';
import 'package:spendwise/shared/widgets/show_message.dart';
import 'package:spendwise/shared/widgets/show_undo.dart';

/// Adds or edits an entry.
class const TransactionFormPage({super.key}) extends StatelessWidget {
  /// Closes the form and offers the undo on the page below.
  void _onDeleted(BuildContext context) {
    final entry = context.read<TransactionFormCubit>().deleted!;
    final repository = context.read<TransactionRepository>();
    showUndo(
      context,
      text: context.texts.entryDeleted,
      onUndo: () => repository.save(entry),
    );
    closePage(context);
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final cubit = context.read<TransactionFormCubit>();
    return BlocListener<TransactionFormCubit, DraftState<TransactionDraft>>(
      listenWhen: (old, now) => old.round != now.round,
      listener: (context, _) => showMessage(context, texts.entrySaved),
      child: DraftForm<TransactionFormCubit, TransactionDraft>(
        title: cubit.isNew ? texts.newEntry : texts.editEntry,
        onDeleted: _onDeleted,
        actions: (context, state) => [
          if (!cubit.isNew)
            IconButton(
              tooltip: texts.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: cubit.delete,
            ),
        ],
        fields: (context, state) {
          final draft = state.draft!;
          final problems = state.problems;
          return [
            EntryFields(
              draft: draft,
              first: state.first!,
              problems: problems,
              autofocus: cubit.isNew,
              types: const [
                TransactionType.expense,
                TransactionType.income,
                TransactionType.refund,
                TransactionType.transfer,
              ],
              onChanged: (edit) => cubit.change(edit(cubit.state.draft!)),
              dates: [
                DateField(
                  label: texts.date,
                  value: draft.date,
                  today: cubit.today,
                  last: cubit.lastDate,
                  error: problems.contains(TransactionProblem.dateInFuture)
                      ? texts.dateInFuture
                      : problems.contains(TransactionProblem.dateTooOld)
                      ? texts.dateTooOld
                      : null,
                  onChanged: (date) =>
                      cubit.change(cubit.state.draft!.copyWith(date: date)),
                ),
              ],
            ),
            PhotosField(
              names: draft.photos,
              onAdd: cubit.addPhoto,
              onRemove: cubit.removePhoto,
            ),
            if (cubit.isNew)
              OutlinedButton(
                onPressed: state.status == DraftStatus.editing
                    ? cubit.submitAndContinue
                    : null,
                child: Text(texts.saveAndAdd),
              ),
          ];
        },
      ),
    );
  }
}
