import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/accounts/presentation/widgets/account_field.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/presentation/widgets/category_field.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/shared/forms/fields.dart';

/// Gets the newest draft. The one on the screen can be a letter behind.
typedef ChangeEntry = void Function(
  TransactionDraft Function(TransactionDraft draft) change,
);

/// The fields that an entry and a recurring transaction share.
class const EntryFields({
  required final TransactionDraft draft,

  /// What the form began with.
  required final TransactionDraft first,
  required final Set<Enum> problems,
  required final List<TransactionType> types,
  required final ChangeEntry onChanged,

  /// Between the accounts and the note.
  required final List<Widget> dates,
  final bool autofocus = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    String? when(TransactionProblem problem, String text) =>
        problems.contains(problem) ? text : null;
    final isTransfer = draft.type == TransactionType.transfer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSizes.medium,
      children: [
        ChoiceField(
          label: texts.entryType,
          value: draft.type,
          options: [
            for (final type in types)
              (
                type,
                switch (type) {
                  TransactionType.expense => texts.expense,
                  TransactionType.income => texts.income,
                  TransactionType.refund => texts.refund,
                  TransactionType.transfer => texts.transfer,
                },
              ),
          ],
          onChanged: (type) => onChanged((draft) => draft.copyWith(type: type)),
        ),
        AmountField(
          label: texts.amount,
          first: first.amountText,
          autofocus: autofocus,
          error:
              amountError(problems, texts) ??
              when(TransactionProblem.amountZero, texts.amountZero),
          onChanged: (text) =>
              onChanged((draft) => draft.copyWith(amountText: text)),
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
            onChanged: (id) => onChanged(
              (draft) => draft.type == TransactionType.income
                  ? draft.copyWith(incomeCategoryId: id)
                  : draft.copyWith(expenseCategoryId: id),
            ),
          ),
        AccountField(
          label: isTransfer ? texts.fromAccount : texts.account,
          selectedId: draft.accountId,
          error: when(TransactionProblem.accountMissing, texts.accountMissing),
          onChanged: (id) =>
              onChanged((draft) => draft.copyWith(accountId: id)),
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
                onChanged((draft) => draft.copyWith(toAccountId: id)),
          ),
        ...dates,
        TextFormField(
          initialValue: first.note,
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
          onChanged: (note) => onChanged((draft) => draft.copyWith(note: note)),
        ),
      ],
    );
  }
}
