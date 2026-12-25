import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/core/errors/failure_text.dart';
import 'package:spendwise/core/extensions/build_context.dart';
import 'package:spendwise/core/theme/app_sizes.dart';
import 'package:spendwise/features/backup/domain/entry_table.dart';
import 'package:spendwise/features/backup/presentation/import_cubit.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/l10n/app_localizations.dart';
import 'package:spendwise/shared/models/typed_text.dart';
import 'package:spendwise/shared/widgets/busy_bar.dart';
import 'package:spendwise/shared/widgets/item_row.dart';
import 'package:spendwise/shared/widgets/message_view.dart';
import 'package:spendwise/shared/widgets/page_body.dart';
import 'package:spendwise/shared/widgets/show_message.dart';

/// Adds entries from a table: first a preview, then the user decides.
class const ImportPage({super.key}) extends StatelessWidget {
  /// A long file with the same mistake everywhere needs no longer list.
  static const _maxProblems = 50;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return BlocConsumer<ImportCubit, ImportState>(
      listener: (context, state) {
        if (state.added case final added?) {
          showMessage(context, texts.imported(added));
          context.pop();
        } else if (state.failure case final failure?
            when state.preview != null) {
          showMessage(context, failureText(failure, texts));
        }
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(texts.importTitle),
          bottom: BusyBar(isBusy: state.isBusy),
        ),
        body: switch (state.preview) {
          null => MessageView(
            title: texts.importChoose,
            text: switch (state.failure) {
              final failure? => failureText(failure, texts),
              null => texts.importText,
            },
            action: texts.chooseFile,
            onAction: state.isBusy ? null : context.read<ImportCubit>().choose,
            isProblem: state.failure != null,
          ),
          final preview => _preview(context, state, preview),
        },
      ),
    );
  }

  Widget _preview(
    BuildContext context,
    ImportState state,
    ImportPreview preview,
  ) {
    final texts = context.texts;
    final cubit = context.read<ImportCubit>();
    final duplicates = preview.rows.where((row) => row.isDuplicate).length;
    final needNew = preview.rows.where((row) => row.needsNew).length;
    final names = [
      for (final account in preview.newAccounts)
        texts.newAccountName(account.name),
      for (final category in preview.newCategories)
        texts.newCategoryName(category.name),
    ];
    return PageBody(
      child: ListView(
        padding: listPadding,
        children: [
          SectionTitle(texts.importFound(preview.rows.length)),
          if (duplicates > 0)
            CheckboxListTile(
              title: Text(texts.importDuplicates(duplicates)),
              subtitle: Text(texts.importDuplicatesHint),
              value: state.choice.withDuplicates,
              onChanged: (value) => cubit.change((
                withDuplicates: value!,
                withNew: state.choice.withNew,
              )),
            ),
          if (needNew > 0)
            CheckboxListTile(
              title: Text(texts.importNew(needNew)),
              subtitle: Text(names.join('\n')),
              value: state.choice.withNew,
              onChanged: (value) => cubit.change((
                withDuplicates: state.choice.withDuplicates,
                withNew: value!,
              )),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSizes.page),
            child: FilledButton(
              onPressed: state.isBusy || state.chosen == 0 ? null : cubit.add,
              child: Text(texts.importAdd(state.chosen)),
            ),
          ),
          if (preview.wrong.isNotEmpty) ...[
            SectionTitle(texts.importWrong(preview.wrong.length)),
            for (final (:line, :problems) in preview.wrong.take(_maxProblems))
              ItemRow(
                title: texts.lineNumber(line),
                subtitle: [
                  for (final problem in problems) _problemText(problem, texts),
                ].join('\n'),
                subtitleLines: null,
              ),
          ],
        ],
      ),
    );
  }
}

String _problemText(Enum problem, AppLocalizations texts) => switch (problem) {
  ImportProblem.date => texts.importDate,
  ImportProblem.type => texts.importType,
  ImportProblem.currency => texts.importCurrency,
  ImportProblem.accountName => texts.importAccountName(Limits.nameLength),
  ImportProblem.categoryName => texts.importCategoryName(Limits.nameLength),
  AmountProblem.missing ||
  AmountProblem.invalid ||
  TransactionProblem.amountZero => texts.importAmount,
  AmountProblem.tooLarge => texts.amountTooLarge,
  TransactionProblem.accountMissing ||
  TransactionProblem.toAccountMissing => texts.importAccount,
  TransactionProblem.categoryMissing => texts.importCategory,
  TransactionProblem.sameAccount => texts.importSameAccount,
  TransactionProblem.dateInFuture => texts.importFuture,
  TransactionProblem.dateTooOld => texts.importTooOld,
  TransactionProblem.noteTooLong => texts.importNote(Limits.noteLength),
  _ => texts.importFields,
};
