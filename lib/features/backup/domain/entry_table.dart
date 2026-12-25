import 'package:spendwise/features/accounts/domain/account.dart';
import 'package:spendwise/features/backup/domain/csv.dart';
import 'package:spendwise/features/categories/domain/category.dart';
import 'package:spendwise/features/transactions/domain/save_transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction.dart';
import 'package:spendwise/features/transactions/domain/transaction_repository.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/typed_text.dart';

/// The first line of the table. Always in English, like the dates and the
/// amounts, so that a program can read it in every country.
const _columns = [
  'date',
  'type',
  'amount',
  'currency',
  'account',
  'to_account',
  'category',
  'note',
];

String writeEntries(Iterable<TransactionItem> items) => writeCsv([
  _columns,
  for (final item in items)
    [
      item.transaction.date.iso,
      item.transaction.details.type.name,
      _twoDigits(item.transaction.amount.paise),
      'INR',
      item.accountName,
      item.toAccountName ?? '',
      item.category?.name ?? '',
      item.transaction.note,
    ],
]);

String _twoDigits(int paise) =>
    '${paise ~/ 100}.${'${paise % 100}'.padLeft(2, '0')}';

enum ImportProblem { fields, date, type, currency, accountName, categoryName }

/// One line of the table that can become an entry.
typedef ImportRow = ({
  int line,
  TransactionDraft draft,

  /// Needs an account or a category that does not exist yet.
  bool needsNew,

  /// An entry with the same date, type, amount, accounts and note exists.
  bool isDuplicate,
});

/// What a file would add.
typedef ImportPreview = ({
  List<ImportRow> rows,
  List<({int line, Set<Enum> problems})> wrong,
  List<Account> newAccounts,
  List<Category> newCategories,
});

/// Reads a table and compares it with what is stored. Null when it is not a
/// table of entries.
ImportPreview? readEntries(
  String text, {
  required List<Account> accounts,
  required List<Category> categories,
  required List<Transaction> existing,
  required DateTime now,
  required String Function() newId,
}) {
  final table = readCsv(text);
  if (table == null || table.isEmpty) return null;
  final titles = [
    for (final title in table.first.fields) title.trim().toLowerCase(),
  ];
  if (titles.length < _columns.length ||
      _columns.indexed.any((column) => titles[column.$1] != column.$2)) {
    return null;
  }

  final newAccounts = <Account>[];
  final newCategories = <Category>[];
  final today = CalendarDate.of(now);
  // Counts, because two equal lines in the file can both be right.
  final known = <Object, int>{};
  for (final entry in existing) {
    known.update(_keyOf(entry), (count) => count + 1, ifAbsent: () => 1);
  }

  String? accountOf(String name) {
    if (name.isEmpty) return null;
    final match = _byName(
      [...accounts, ...newAccounts],
      name,
      (account) => account.name,
      (account) => account.isArchived,
    );
    if (match != null) return match.id;
    final account = Account(
      id: newId(),
      name: name,
      type: AccountType.cash,
      openingBalance: .zero,
      createdAt: now,
    );
    newAccounts.add(account);
    return account.id;
  }

  String? categoryOf(String name, CategoryKind kind) {
    if (name.isEmpty) return null;
    final match = _byName(
      [
        for (final category in [...categories, ...newCategories])
          if (category.kind == kind) category,
      ],
      name,
      (category) => category.name,
      (category) => category.isArchived,
    );
    if (match != null) return match.id;
    final category = Category(
      id: newId(),
      kind: kind,
      name: name,
      icon: 'other',
      color: 'grey',
      createdAt: now,
    );
    newCategories.add(category);
    return category.id;
  }

  final rows = <ImportRow>[];
  final wrong = <({int line, Set<Enum> problems})>[];
  for (final (:line, :fields) in table.skip(1)) {
    if (fields.length < _columns.length) {
      wrong.add((line: line, problems: {ImportProblem.fields}));
      continue;
    }
    final [date, typeName, amount, currency, from, to, category, ...] = [
      for (final field in fields) field.trim(),
    ];
    final day = CalendarDate.tryParse(date);
    final type = TransactionType.values
        .where((type) => type.name == typeName.toLowerCase())
        .firstOrNull;
    // An unknown name is only wrong when it could not become a new one.
    final problems = <Enum>{
      if (day == null) ImportProblem.date,
      if (type == null) ImportProblem.type,
      if (currency.toUpperCase() != 'INR') ImportProblem.currency,
      if (checkName(from) == NameProblem.tooLong ||
          checkName(to) == NameProblem.tooLong)
        ImportProblem.accountName,
      if (checkName(category) == NameProblem.tooLong)
        ImportProblem.categoryName,
    };
    if (day == null || type == null || problems.isNotEmpty) {
      wrong.add((line: line, problems: problems));
      continue;
    }
    final isTransfer = type == TransactionType.transfer;
    final accountsBefore = newAccounts.length;
    final categoriesBefore = newCategories.length;
    final kind = type == TransactionType.income
        ? CategoryKind.income
        : CategoryKind.expense;
    final categoryId = isTransfer ? null : categoryOf(category, kind);
    final draft = TransactionDraft(
      date: day,
      type: type,
      amountText: amount,
      accountId: accountOf(from),
      toAccountId: isTransfer ? accountOf(to) : null,
      incomeCategoryId: kind == CategoryKind.income ? categoryId : null,
      expenseCategoryId: kind == CategoryKind.expense ? categoryId : null,
      note: fields[7].trim(),
    );
    final found = {
      ...checkEntry(draft),
      if (today < day) TransactionProblem.dateInFuture,
    };
    if (found.isNotEmpty) {
      // A line that is not used must not leave a new name behind.
      newAccounts.length = accountsBefore;
      newCategories.length = categoriesBefore;
      wrong.add((line: line, problems: found));
      continue;
    }
    final key = _keyOf(entryOf(draft, id: '', createdAt: now));
    final left = known[key] ?? 0;
    if (left > 0) known[key] = left - 1;
    rows.add((
      line: line,
      draft: draft,
      isDuplicate: left > 0,
      needsNew:
          newAccounts.any(
            (a) => a.id == draft.accountId || a.id == draft.toAccountId,
          ) ||
          newCategories.any((c) => c.id == draft.categoryId),
    ));
  }
  return (
    rows: rows,
    wrong: wrong,
    newAccounts: newAccounts,
    newCategories: newCategories,
  );
}

Transaction entryOf(
  TransactionDraft draft, {
  required String id,
  required DateTime createdAt,
}) => Transaction(
  id: id,
  createdAt: createdAt,
  amount: readAmount(draft.amountText).money!,
  date: draft.date,
  accountId: draft.accountId!,
  note: draft.note,
  details: detailsOf(draft),
);

Object _keyOf(Transaction entry) => (
  entry.date,
  entry.details.type,
  entry.amount,
  entry.accountId,
  switch (entry.details) {
    Transfer(:final toAccountId) => toAccountId,
    _ => null,
  },
  entry.note,
);

/// Capital letters do not matter. An active one comes before an archived one.
T? _byName<T>(
  List<T> all,
  String name,
  String Function(T) nameOf,
  bool Function(T) isArchived,
) {
  final matches = [
    for (final one in all)
      if (nameOf(one).toLowerCase() == name.toLowerCase()) one,
  ];
  return matches.where((one) => !isArchived(one)).firstOrNull ??
      matches.firstOrNull;
}
