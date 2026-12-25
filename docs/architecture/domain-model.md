# Domain model

The domain layer holds the words and the rules of SpendWise. It is plain Dart, without Flutter and without a database. If you want to understand the app, start here.

The code below uses primary constructors, which are new in Dart 3.13: `final class const Money(final int paise)` declares the field and the constructor in one line. A dot without a name, as in `.near`, is short for `BudgetLevel.near` (Dart 3.10).

## Glossary

One word for one thing, in the code, on the screen and in these documents.

| Word | Meaning |
|---|---|
| **Transaction** or **entry** | One income, expense, refund or transfer on one day |
| **Database transaction** | A technical term: several changes that are saved together or not at all. Always written in full |
| **Income** | Money that comes in |
| **Expense** | Money that goes out |
| **Refund** | Money back for an earlier expense. It lowers the spending of its category and is not income |
| **Transfer** | Money moved between two own accounts. It is neither income nor spending |
| **Spending** | Expenses minus refunds |
| **Savings** | Income minus spending in a period. The account type "savings" is something else |
| **Account** | A place where money is, or a debt: cash, bank, savings, credit card, loan |
| **Opening balance** | What an account held before its first entry |
| **Balance** | Opening balance plus all entries of the account |
| **Total balance** | The sum of all balances. Debts lower it |
| **Balance correction** | An entry the app adds when the user types in the real balance |
| **Category** | What an entry was for. Its *kind* is income or expense |
| **Budget** | A spending plan for one category or for everything |
| **Limit** | The amount a budget allows in one month |
| **Month** | A budget and report month. It can start on another day than the 1st |
| **Recurring transaction** | A plan that creates an entry on each due date |
| **Due date** | A day for which a recurring transaction creates an entry |
| **Savings goal** | An amount to save up, with a name |
| **Contribution** | Money set aside for a goal |
| **Archived** | No longer offered in forms. History and reports keep it |
| **Backup** | An exact copy of everything, which the app can restore |
| **Export** | A table for a spreadsheet. It cannot be restored |

## Value objects

Four small types replace bare numbers and dates. The compiler then refuses to add paise to a number of days.

| Type | What it is | What it prevents |
|---|---|---|
| `Money` | Whole paise, with `+`, `-` and a parser for typed text | Floating point, and mixing paise with rupees |
| `CalendarDate` | Year, month and day, nothing else | A day that shifts with the time zone or a clock change |
| `YearMonth` | A budget or report month, with its first and last day for a given start day | Two screens with two ideas of "January" |
| `DateRange` | First day, and the day after the last one | An entry counted twice, or missed, at the end of a month |

`Money` has no currency field, because there is only one currency. If a second one comes, adding two currencies must become an error, and this is the one class to change.

## Entities

| Entity | Fields | Worth knowing |
|---|---|---|
| `Account` | id, name, type, opening balance, archived at, created at | `type.isDebt` is true for credit card and loan. The table also stores the currency `INR`, which nothing reads yet |
| `Category` | id, kind, name, icon, colour, archived at, created at | The kind never changes. `isBuiltIn` protects the two balance corrections |
| `Transaction` | id, details, amount, date, account, note, photos, created at | `details` holds what differs from type to type. `source` remembers the recurring transaction and the due date it came from, and a transfer can carry the goal it is for |
| `Budget` | id, category or none, limits | `limitIn(month)` finds the limit that applies |
| `BudgetLimit` | month, only this month or not, limit or none | |
| `RecurringTransaction` | id, details, amount, account, note, frequency, start, end, next due date, reminder, created at | Uses the same `details` as a transaction |
| `SavingsGoal` | id, name, target, target date, account, archived at, created at | "Completed" is not a field. It follows from the contributions |
| `GoalContribution` | id, goal, amount, date, created at | Only for goals without an account |
| `AppSettings` | first day of month and week, theme, reminder time | The time of the last backup is stored beside them, but belongs to the backup |

An entity does not know its balance or its progress. Those are results, and they come with the lists that need them: `AccountBalance` is an account with its balance, `GoalProgress` a goal with the amount saved.

### Transaction: wrong mixes cannot be written down

A transfer has a second account and no category. An expense has a category and no second account. With one class and many optional fields, every reader would have to remember that. Here the type system does:

```dart
enum TransactionType { income, expense, refund, transfer }

/// The part that differs from type to type. A transfer has no category and an
/// expense has no second account, so a wrong mix cannot even be written down.
sealed class const TransactionDetails() extends Equatable {
  TransactionType get type;
}

final class const Expense(final String categoryId) extends TransactionDetails {
  @override
  TransactionType get type => .expense;
  @override
  List<Object?> get props => [categoryId];
}

final class const Transfer(final String toAccountId, {final String? goalId})
    extends TransactionDetails {
  @override
  TransactionType get type => .transfer;
  @override
  List<Object?> get props => [toAccountId, goalId];
}
```

`Income` and `Refund` look like `Expense`. The database repeats the same rule with checks, because data can also come from a backup or an import.

## Rules as functions

Each rule exists once, as a small function that needs no database and no screen. That makes it easy to test with many values.

| Rule | Answers | Used by |
|---|---|---|
| `percentOf(part, whole)` | The share in whole percent, or nothing if there is no whole | Dashboard, budgets, reports, goals |
| `Budget.limitIn(month)` | The month's own limit, or else the latest one that started before | Budgets, dashboard, warnings |
| `BudgetStatus(spent, limit)` | Remaining, percent, and the level: fine, near, reached or over | Budgets, dashboard, warnings |
| `occurrences(start, frequency)` | All due dates, counted from the first one | Recurring transactions, reminders, "Coming up" |
| `YearMonth.containing(date, startDay)` | The month a day belongs to | Everything with a month |
| `ReportCalendar.around(date, period)` | The days of a week, month or year, with the first day from the settings | Reports |
| `ReportCalendar.split(dates, part)` | The parts for the bars. Every day is in exactly one of them | Reports |
| `groupDays(days, periods)` | Daily totals put together into these parts | Reports |
| `dueReminders(plans, now, time)` | The nearest 50 reminders | `app_jobs.dart` |
| `checkEntry(draft)` | What is wrong with an amount, account or category | Entries and recurring transactions |

```dart
enum BudgetLevel { fine, near, reached, over }

/// The one place that decides how a budget stands. It compares paise. The
/// rounded percentage is only for display.
final class const BudgetStatus({
  required final Money spent,
  required final Money limit,
}) {
  Money get remaining => limit - spent;
  int get percent => percentOf(spent.paise, limit.paise)!;

  BudgetLevel get level {
    if (spent.paise > limit.paise) return .over;
    if (spent.paise == limit.paise) return .reached;
    if (spent.paise * 100 >= limit.paise * 80) return .near;
    return .fine;
  }
}
```

₹499.99 of ₹500.00 gives 100 percent and the level `near`. That is on purpose: the bar looks full, and the app does not claim that the limit is reached.

## Repositories

A repository is the only way to read or change stored data. The domain layer defines *what* it can do. The data layer decides *how*.

- Methods that start with `watch` send the current value and send it again after every change. No screen has to reload.
- A write returns a `Result`: `Ok`, or `Err` with a `Failure` that says why.
- `save` adds a record, or replaces the one with the same id.

Milestone 4:

```dart
abstract interface class TransactionRepository {
  Stream<List<TransactionItem>> watch(TransactionFilter filter, {required int limit});
  Future<List<TransactionItem>> list(TransactionFilter filter, {required int limit});

  /// The newest entries of an account, with the balance after each.
  Future<List<AccountHistoryItem>> history(String accountId, {required int limit});
  Future<Transaction?> find(String id);
  Future<String?> lastUsedAccountId();
  Future<Set<String>> photoNames();
  Future<Result<void>> save(Transaction transaction);

  /// Gives back what was deleted. Saving that again is the undo.
  Future<Result<Transaction>> delete(String id);
}

abstract interface class AccountRepository {
  Stream<List<AccountBalance>> watchBalances();
  Future<List<AccountBalance>> balances();

  /// The account and its newest entries, read at one moment.
  Stream<AccountHistory?> watchHistory(String id, {required int limit});

  /// Whether an entry uses it. Then it can only be archived.
  Future<bool> isUsed(String id);
  Future<Result<void>> save(Account account);
  Future<Result<void>> delete(String id);
}

abstract interface class CategoryRepository {
  Stream<List<Category>> watchAll();
  Future<List<Category>> all();
  Future<bool> isUsed(String id);
  Future<Result<void>> save(Category category);
  Future<Result<void>> delete(String id);
}

abstract interface class SettingsRepository {
  Stream<AppSettings> watch();
  Future<Result<void>> save(AppSettings settings);
}

abstract interface class DashboardRepository {
  /// Everything on the dashboard, read at one moment. No month means today's.
  Stream<DashboardData> watch({YearMonth? month});
}
```

Milestone 5:

```dart
abstract interface class BudgetRepository {
  /// The budgets of the current month, and again after every change.
  Stream<BudgetMonth> watchCurrent();

  /// Any month, once. No month means today's.
  Future<BudgetMonth> read({YearMonth? month});

  /// Null when the budget does not exist (any more).
  Stream<BudgetHistory?> watchHistory(String id);

  Future<Budget?> find(String id);

  /// The budget of a category, or the one for everything. It can have ended.
  Future<Budget?> findFor(String? categoryId);

  /// The month of today. It depends on the settings.
  Future<YearMonth> currentMonth();

  /// Adds it with its limits, or replaces the one with the same id.
  Future<Result<void>> save(Budget budget);

  Future<Result<void>> delete(String id);

  /// Ok(false) means that this warning was already given in this month.
  Future<Result<bool>> recordAlert(
    String budgetId,
    YearMonth month,
    int threshold,
  );
}

abstract interface class RecurringRepository {
  /// All of them, the next one due first and ended ones last, and again after
  /// every change.
  Stream<List<RecurringItem>> watchAll();

  /// Null when it does not exist (any more).
  Future<RecurringTransaction?> find(String id);

  /// Adds it, or replaces the one with the same id, and creates its entries
  /// that are due until [today]. All of it, or nothing.
  Future<Result<void>> save(RecurringTransaction recurring, CalendarDate today);

  /// The entries it has created stay.
  Future<Result<void>> delete(String id);

  /// How many entries are due until [today] and do not exist yet.
  Future<int> countDue(CalendarDate today);

  /// Creates them, and moves the next due dates. All of it, or nothing.
  Future<Result<void>> createDue(CalendarDate today);
}

abstract interface class GoalRepository {
  /// All goals sorted by name, archived ones too, and again after every
  /// change.
  Stream<List<GoalProgress>> watchAll();

  /// One goal with all its contributions. Null when it does not exist (any
  /// more).
  Stream<GoalDetail?> watchDetail(String id);

  /// The same, once.
  Future<GoalDetail?> detail(String id);

  /// Adds it, or replaces the one with the same id.
  Future<Result<void>> save(SavingsGoal goal);

  /// Its transfers stay as normal transfers. Its other contributions go.
  Future<Result<void>> delete(String id);

  Future<Result<void>> saveContribution(GoalContribution contribution);

  /// Gives back what was deleted. Saving that again is the undo.
  Future<Result<GoalContribution>> deleteContribution(String id);
}

abstract interface class ReportRepository {
  /// Again after every change.
  Stream<Report> watch(ReportRequest request);
}
```

The repositories for accounts and categories also have `usedBy(id)`. It returns the kinds and names of the budgets, goals and recurring transactions that still need the record.

Two use cases of the first plan are not there. `PlanReminders` became the function `dueReminders`, because the only other step is one call of the service. `WatchReport` became `ReportCalendar`, because everything else is a single read.

Milestone 6:

```dart
abstract interface class BackupRepository {
  /// When a backup was last saved, and again after every change.
  Stream<DateTime?> watchLast();

  Future<DataSummary> current();

  /// Writes one file with all data and photos, and reads it once to be sure.
  Future<Result<File>> create({String? password});

  /// The user has put the file somewhere.
  Future<Result<void>> markSaved();

  /// Reads and checks a backup. The data of the app stays as it is.
  Future<Result<OpenedBackup>> open(File file, {String? password});

  /// Replaces all data: completely, or not at all.
  Future<Result<void>> restore(OpenedBackup backup);

  /// Deletes the files that [create] and [open] have left behind.
  Future<void> cleanUp();

  /// Deletes all data and photos, and begins like a new app.
  Future<Result<void>> eraseAll();
}
```

Two small ones do not deserve the name repository: `LockStore` keeps the PIN check, and `ImportStore` adds all imported entries or none. The interfaces that hide a plugin are in the [architecture](architecture.md#services).

## Use cases

A use case is one action of the user that has a rule or more than one step.

**A use case exists only if it does more than pass a call on.** Showing a list, deleting an entry or undoing the delete is a single repository call, so the BLoC makes it directly. The project brief asks for use cases *and* for no unnecessary abstractions. This line decides between the two.

| Use case | What it adds | When |
|---|---|---|
| `SaveTransaction` | Checks amount, date, accounts and category, and reports all problems together | M4 |
| `SaveAccount` | Checks the name, and turns "I owe ₹500" into a negative opening balance | M4 |
| `CorrectBalance` | Works out the difference and adds one entry for it | M4 |
| `SaveCategory` | Checks the name, protects the built-in ones | M4 |
| `ArchiveAccount`, `ArchiveCategory` | Refuse while a budget, goal or recurring transaction still needs the record | M5 |
| `SetBudgetLimit` | "Only this month" or "from this month on", never an earlier month | M5 |
| `RemoveBudget` | Ends the budget from this month on and keeps the past | M5 |
| `CheckBudgetAlerts` | Decides which warning is due and makes sure it is sent once | M5 |
| `SaveRecurring` | Checks the plan, then creates what is due | M5 |
| `CreateDueTransactions` | Counts first and asks if there are more than 100, then creates | M5 |
| `SaveGoal` | Checks name, target and date | M5 |
| `AddContribution` | A transfer or a plain record, depending on the goal | M5 |
| `AppLock` | Counts an attempt before it checks it, and makes the next one wait ([rules](security-and-backup.md#app-lock)) | M6 |
| `EntryExchange` | Export, the preview of an import, and adding the chosen lines ([rules](security-and-backup.md#export-and-import)) | M6 |
| `EraseAllData` | Deletes the data and the photos, and only then the PIN. The reminders follow by themselves | M6 |

The first plan had `SetPin`, `Unlock`, `ExportCsv` and `ImportCsv` as single classes. Each pair shares its rules and its parts, so each became one class. Creating and restoring a backup has many steps but no rule of its own, so it is in `BackupRepository`.

## Where a rule is checked

Example: "a transfer needs two different accounts".

| Place | What it does | Why it is not enough alone |
|---|---|---|
| Form | Does not offer the first account in the second list | A later change could forget it |
| Use case | Returns `InvalidInput({sameAccount})`, and the form shows the text beside the field | An import does not go through the form |
| Database | `CHECK (to_account_id IS NOT account_id)` | It can refuse, but not explain |

The use case is for people, the database is for safety. A test makes sure both agree on the limits, such as the largest amount and the longest note.
