import 'dart:convert';
import 'dart:io';

import 'package:spendwise/core/errors/failure.dart';
import 'package:spendwise/core/errors/result.dart';
import 'package:spendwise/core/utils/clock.dart';
import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/accounts/domain/account_repository.dart';
import 'package:spendwise/features/backup/domain/entry_table.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/categories/domain/category_repository.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/date_range.dart';

/// Adds imported entries.
// One method, but it needs the database, so it cannot be a function.
abstract interface class ImportStore {
  /// All of them, or none.
  Future<Result<void>> addAll({
    required List<Account> accounts,
    required List<Category> categories,
    required List<Transaction> entries,
  });
}

/// Which lines of a file the user wants.
typedef ImportChoice = ({bool withDuplicates, bool withNew});

List<ImportRow> chosenRows(ImportPreview preview, ImportChoice choice) => [
  for (final row in preview.rows)
    if ((choice.withDuplicates || !row.isDuplicate) &&
        (choice.withNew || !row.needsNew))
      row,
];

/// Entries as a table for a spreadsheet, and back.
final class const EntryExchange(
  final AccountRepository _accounts,
  final CategoryRepository _categories,
  final TransactionRepository _transactions,
  final ImportStore _store,

  /// A place for files that nobody needs for long.
  final Directory _folder,
  final Clock _now,
  final String Function() _newId,
) {
  static const int _all = 1 << 40;

  /// Writes the entries of [dates], or all of them, the oldest first.
  Future<Result<File>> write(DateRange? dates) async {
    try {
      final items = await _transactions.list(
        TransactionFilter(dates: dates),
        limit: _all,
      );
      await _folder.create(recursive: true);
      final name = 'SpendWise-transactions-${CalendarDate.of(_now())}.csv';
      return Ok(
        await File('${_folder.path}/$name')
            .writeAsString(writeEntries(items.reversed), flush: true),
      );
    } on FileSystemException catch (error) {
      return Err(
        error.osError?.errorCode == 28
            ? const StorageFull()
            : const StorageFailed(),
      );
    } on Exception {
      return const Err(StorageFailed()); // The entries cannot be read.
    }
  }

  /// What [file] would add. Changes nothing.
  Future<Result<ImportPreview>> read(File file) async {
    try {
      final text = utf8.decode(await file.readAsBytes());
      final stored = await _transactions.list(
        const TransactionFilter(),
        limit: _all,
      );
      final preview = readEntries(
        text,
        accounts: [for (final item in await _accounts.balances()) item.account],
        categories: await _categories.all(),
        existing: [for (final item in stored) item.transaction],
        now: _now(),
        newId: _newId,
      );
      return preview == null
          ? const Err(BadFile(FileProblem.notATable))
          : Ok(preview);
    } on FormatException {
      return const Err(BadFile(FileProblem.notATable));
    } on FileSystemException {
      return const Err(BadFile(FileProblem.unreachable));
    } on Exception {
      return const Err(StorageFailed()); // The entries cannot be read.
    }
  }

  /// Adds the chosen lines. A new account or category comes only with a line
  /// that uses it.
  Future<Result<int>> add(ImportPreview preview, ImportChoice choice) async {
    final rows = chosenRows(preview, choice);
    final accounts = {
      for (final row in rows) ...{row.draft.accountId, row.draft.toAccountId},
    };
    final categories = {for (final row in rows) row.draft.categoryId};
    final result = await _store.addAll(
      accounts: [
        for (final account in preview.newAccounts)
          if (accounts.contains(account.id)) account,
      ],
      categories: [
        for (final category in preview.newCategories)
          if (categories.contains(category.id)) category,
      ],
      entries: [
        for (final row in rows)
          entryOf(row.draft, id: _newId(), createdAt: _now()),
      ],
    );
    return switch (result) {
      Ok() => Ok(rows.length),
      Err(:final failure) => Err(failure),
    };
  }
}
