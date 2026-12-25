import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_field.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_field.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/features/transactions/presentation/transaction_form_cubit.dart';
import 'package:spendwise/features/transactions/presentation/widgets/photos_field.dart';
import 'package:spendwise/shared/forms/draft_cubit.dart';
import 'package:spendwise/shared/forms/draft_form.dart';
import 'package:spendwise/shared/forms/fields.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/widgets/show_message.dart';

/// Adds or edits an entry.
class const TransactionFormPage({super.key}) extends StatelessWidget {
  /// Closes the form and offers the undo on the page below.
  void _onDeleted(BuildContext context) {
    final texts = context.texts;
    final entry = context.read<TransactionFormCubit>().deleted!;
    final repository = context.read<TransactionRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final waits = MediaQuery.accessibleNavigationOf(context);
    closePage(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texts.entryDeleted),
          duration: const Duration(seconds: 8),
          // With a screen reader, finding the button takes longer.
          persist: waits,
          action: SnackBarAction(
            label: texts.undo,
            onPressed: () async {
              if (await repository.save(entry) case Err(:final failure)) {
                messenger.showSnackBar(
                  SnackBar(content: Text(failureText(failure, texts))),
                );
              }
            },
          ),
        ),
      );
  }

  Future<void> _chooseDate(BuildContext context, CalendarDate date) async {
    final cubit = context.read<TransactionFormCubit>();
    final chosen = await showDatePicker(
      context: context,
      initialDate: date.asDateTime,
      currentDate: cubit.today.asDateTime,
      firstDate: cubit.firstDate.asDateTime,
      lastDate: cubit.lastDate.asDateTime,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (chosen == null || cubit.isClosed) return;
    cubit.change(cubit.state.draft!.copyWith(date: CalendarDate.of(chosen)));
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
          String? when(TransactionProblem problem, String text) =>
              problems.contains(problem) ? text : null;
          final isTransfer = draft.type == TransactionType.transfer;
          return [
            ChoiceField(
              label: texts.entryType,
              value: draft.type,
              options: [
                (TransactionType.expense, texts.expense),
                (TransactionType.income, texts.income),
                (TransactionType.refund, texts.refund),
                (TransactionType.transfer, texts.transfer),
              ],
              onChanged: (type) => cubit.change(draft.copyWith(type: type)),
            ),
            AmountField(
              label: texts.amount,
              first: state.first!.amountText,
              autofocus: cubit.isNew,
              error:
                  amountError(problems, texts) ??
                  when(TransactionProblem.amountZero, texts.amountZero),
              onChanged: (text) =>
                  cubit.change(cubit.state.draft!.copyWith(amountText: text)),
            ),
            if (!isTransfer)
              CategoryField(
                // Another list for income.
                kind: draft.type == TransactionType.income
                    ? CategoryKind.income
                    : CategoryKind.expense,
                selectedId: draft.categoryId,
                error: when(
                  TransactionProblem.categoryMissing,
                  texts.categoryMissing,
                ),
                onChanged: (id) => cubit.change(
                  draft.type == TransactionType.income
                      ? cubit.state.draft!.copyWith(incomeCategoryId: id)
                      : cubit.state.draft!.copyWith(expenseCategoryId: id),
                ),
              ),
            AccountField(
              label: isTransfer ? texts.fromAccount : texts.account,
              selectedId: draft.accountId,
              error: when(
                TransactionProblem.accountMissing,
                texts.accountMissing,
              ),
              onChanged: (id) =>
                  cubit.change(cubit.state.draft!.copyWith(accountId: id)),
            ),
            if (isTransfer)
              AccountField(
                label: texts.toAccount,
                selectedId: draft.toAccountId,
                exceptId: draft.accountId,
                error:
                    when(
                      TransactionProblem.toAccountMissing,
                      texts.accountMissing,
                    ) ??
                    when(TransactionProblem.sameAccount, texts.sameAccount),
                onChanged: (id) =>
                    cubit.change(cubit.state.draft!.copyWith(toAccountId: id)),
              ),
            PickField(
              label: texts.date,
              value: formatDay(draft.date),
              leading: const Icon(Icons.calendar_today_outlined),
              error:
                  when(TransactionProblem.dateInFuture, texts.dateInFuture) ??
                  when(TransactionProblem.dateTooOld, texts.dateTooOld),
              onTap: () => unawaited(_chooseDate(context, draft.date)),
            ),
            TextFormField(
              initialValue: state.first!.note,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: texts.note,
                errorMaxLines: 3,
                errorText: when(
                  TransactionProblem.noteTooLong,
                  texts.noteTooLong(Limits.noteLength),
                ),
              ),
              onChanged: (note) =>
                  cubit.change(cubit.state.draft!.copyWith(note: note)),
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
