# Architecture

How SpendWise is built, and why. This is the first document to read. The others go deeper:

| Document | Question it answers |
|---|---|
| [Requirements](requirements.md) | What must the app do? |
| [Domain model](domain-model.md) | Which words, rules, repositories and use cases are there? |
| [Database design](database-design.md) | How is the data stored and protected? |
| [Packages](packages.md) | Which packages are used, and why? |
| [Security and backup](security-and-backup.md) | How is private data kept safe, and how does it survive a lost phone? |
| [Testing plan](testing-plan.md) | How do we know that it works? |

## The idea in one picture

```mermaid
flowchart TB
  subgraph presentation["Presentation: what the user sees"]
    page["Page and widgets"] --> bloc["BLoC or Cubit"]
  end
  subgraph domain["Domain: words and rules, plain Dart"]
    usecase["Use case"] --> repo["Repository interface"]
    entity["Entities and value objects"]
  end
  subgraph data["Data: how it is stored"]
    impl["Repository with Drift"] --> db[("SQLite")]
  end
  bloc --> usecase
  bloc -->|"simple reads"| repo
  impl -.->|"implements"| repo
```

| Layer | Contains | Must not know |
|---|---|---|
| Presentation | Pages, widgets, BLoCs | SQL, Drift, plugins |
| Domain | Entities, value objects, repository interfaces, use cases | Flutter, Drift, any other layer |
| Data | Repositories with Drift, mappers from table rows to entities | Widgets and BLoCs |

The important arrow is the dotted one. The data layer depends on the domain, not the other way round. So a rule about money can be tested without a screen and without a database, and the database could be replaced without touching a rule.

**What it costs:** more files, and a mapper between table row and entity. For a list of notes that would be too much. Here it pays off, because the rules about balances, months and budgets are the difficult part of the app.

## Folders

```text
lib/
  main.dart            Starts the app. One line
  bootstrap.dart       Opens the phone's services and the database, connects the parts, handles unexpected errors
  injection.dart       Says which class stands behind which interface
  app.dart             Theme, language, router
  app_jobs.dart        What the app does without a page: due entries, reminders, budget warnings
  core/                Used by several features
    constants/         Limits, such as the largest amount
    database/        * Tables, queries, migrations, translation of database errors
    errors/            Result and Failure
    extensions/        Short access to theme and texts
    helpers/           Amounts and dates as text, first day of the week
    routing/           All routes, and the frame with the navigation
    services/          Interfaces for plugins, each with its implementation
    theme/             Colours, text styles, distances
    utils/             Clock and id generator
  features/
    transactions/      Every feature has the same three folders:
      data/              repository with Drift, mapper
      domain/            entities, repository interface, use cases
      presentation/      pages, widgets, BLoCs
    accounts/  budgets/  categories/  dashboard/  goals/  recurring/  reports/  settings/
    security/        * App lock
    backup/          * Backup, restore, export, import, erase
  l10n/              * All texts
  shared/
    models/            Money, CalendarDate, YearMonth, DateRange
    widgets/           Reusable parts of the design system
    loading/         * Pages that follow the database
    forms/           * What every form does
```

The structure is the one from the project brief. The folders marked with `*` are additions:

| Added | Reason |
|---|---|
| `core/database/` | Balances and reports join the tables of several features, and Drift has one database class for all of them |
| `features/security/`, `features/backup/` | Together with `settings` they would form one large feature with three jobs |
| `l10n/` | Flutter's own tool creates the texts there |
| `shared/loading/`, `shared/forms/` | Every page has to load, fail and try again. Every form has to check, save once and ask before typed text is lost. Written once, it cannot be forgotten |

A folder is created when it gets its first file. Empty folders would only suggest work that is not done.

**Import rules**, checked by a test:

1. `domain/` and `shared/models/` import neither Flutter nor Drift.
2. Only `core/database/` and `data/` import Drift.
3. A feature may use the `domain/` and the `presentation/widgets/` of another feature, for example the category picker. It never uses its `data/`, pages or BLoCs. One thing is excepted: a `data/` file may use the row mapper of another feature, because recurring transactions create real entries.
4. `core/` knows no feature. One file is excepted: the route table has to name the pages.
5. Each plugin is imported in exactly one file.

## Important files

The most important files and their single job. The colours and widgets are in the [design system](design-system.md).

| File | Job |
|---|---|
| `bootstrap.dart` | The start, step by step ([below](#start-of-the-app)) |
| `injection.dart` | The only list of "this interface, that class" |
| `core/database/tables.drift` | The tables from the [database design](database-design.md) |
| `core/database/queries.drift` | All queries with sums and joins. Drift checks them while building |
| `core/database/app_database.dart` | Version number, migrations, the first start, and `watchTogether` |
| `core/database/open_database.dart` | Where the file is, and the connection settings |
| `core/database/first_data.dart` | The account "Cash" and the first categories |
| `core/database/guard.dart` | Turns a database error into a `Failure`. No other file knows SQLite's error codes |
| `core/errors/result.dart`, `failure.dart` | The two types every write returns |
| `core/errors/failure_text.dart` | One text for each `Failure`. Only the texts for wrong fields are in the forms |
| `core/routing/routes.dart` | All addresses, so no page writes one by hand |
| `core/routing/app_router.dart` | Which page belongs to which address, and which Cubit it gets |
| `core/database/replace_data.dart` | Replaces all rows with those of a backup, or erases them |
| `core/services/phone.dart`, `open_phone.dart` | All services of the phone in one object. A test gives the app a fake phone |
| `core/services/photo_store.dart`, `phone_photo_store.dart` | The interface for photos, and the class that uses the camera, the gallery and the files |
| `shared/loading/watch_cubit.dart`, `watch_view.dart` | Loading, ready, or failed with "Try again" |
| `shared/forms/draft_cubit.dart`, `draft_form.dart` | The logic and the page around the fields of every form |
| `shared/models/money.dart` | Amounts, and reading a typed amount |
| `shared/models/year_month.dart` | When a month starts and ends |
| `features/transactions/domain/transaction.dart` | The entity |
| `features/transactions/domain/save_transaction.dart` | The draft of the form, and all checks for a valid entry |
| `features/transactions/data/drift_transaction_repository.dart` | Reading and writing with Drift |
| `features/transactions/data/transaction_mapper.dart` | Table row to entity, and back |
| `features/transactions/presentation/transactions_bloc.dart` | List, search, filters, more entries at the end |
| `features/transactions/presentation/transaction_form_cubit.dart` | The form: first values, photos, "Save and add another", delete |
| `features/accounts/data/drift_account_repository.dart` | Balances, and the history read together with them |
| `features/dashboard/data/drift_dashboard_repository.dart` | All figures of the dashboard, read at one moment |
| `app_jobs.dart` | Creates due entries at the start and on return, plans the reminders, warns about budgets |
| `core/services/notifications.dart`, `phone_notifications.dart` | The interface for notifications, and the class that uses the plugin |
| `features/recurring/domain/recurring.dart` | Due dates: `occurrences` |
| `features/recurring/domain/create_due_transactions.dart` | Creates what is due, and asks first if there is very much |
| `features/recurring/domain/due_reminders.dart` | Which reminders to plan: the nearest 50 |
| `features/budgets/domain/budget.dart` | Which limit applies in a month, and how a budget stands |
| `features/budgets/domain/set_budget_limit.dart`, `remove_budget.dart` | Changing and ending a budget without touching the past |
| `features/budgets/domain/budget_alerts.dart` | Which warning is due |
| `features/goals/domain/add_contribution.dart` | A transfer or a plain record |
| `features/reports/domain/report_calendar.dart` | Which days belong to a period, the period before it, and its parts |
| `features/reports/domain/report.dart` | Everything in a report, and `groupDays` |
| `features/security/domain/app_lock.dart` | The rules of the lock: when a PIN is checked, and how long to wait |
| `features/security/data/secure_lock_store.dart` | Keeps the lock in secure storage, and knows "unreadable" from "no lock" |
| `features/security/presentation/app_lock_cubit.dart`, `app_lock_gate.dart` | Locked or not, and the cover over the whole app |
| `features/backup/data/backup_file.dart` | The ZIP file: writing, reading, and refusing |
| `features/backup/data/drift_backup_repository.dart` | The steps of a backup, a restore and of erasing |
| `features/backup/domain/csv.dart`, `entry_table.dart` | The CSV format, and entries as its lines and back |
| `features/backup/domain/entry_exchange.dart` | Export, the preview of an import, and adding the chosen lines |
| `shared/widgets/amount_chart.dart` | Every chart in the app, with its list. The only file that knows `fl_chart` |

## Data flow 1: saving an expense

```mermaid
sequenceDiagram
  actor user as User
  participant page as TransactionFormPage
  participant cubit as TransactionFormCubit
  participant usecase as SaveTransaction
  participant repo as TransactionRepository
  participant db as Database
  user->>page: taps Save
  page->>cubit: submit()
  cubit->>usecase: call(draft)
  alt something is wrong
    usecase-->>cubit: Err(InvalidInput)
    cubit-->>page: state with the problems
    page-->>user: a text beside each wrong field
  else everything is right
    usecase->>repo: save(transaction)
    repo->>db: one database transaction
    db-->>repo: stored
    repo-->>usecase: Ok
    usecase-->>cubit: Ok
    cubit-->>page: state "saved"
    page-->>user: the form closes
  end
```

The use case collects all problems before it answers. The form asks the same function while the user corrects a field, so a message disappears as soon as its field is right:

```dart
    return {
      ?problem,
      if (money == Money.zero) TransactionProblem.amountZero,
      if (draft.accountId == null) TransactionProblem.accountMissing,
      if (isTransfer && draft.toAccountId == null)
        TransactionProblem.toAccountMissing,
      if (!isTransfer && draft.categoryId == null)
        TransactionProblem.categoryMissing,
      if (isTransfer &&
          draft.accountId != null &&
          draft.accountId == draft.toAccountId)
        TransactionProblem.sameAccount,
      // An old entry may keep a date that a wrong clock put in the future.
      if (today < draft.date && draft.date != original?.date)
        TransactionProblem.dateInFuture,
      if (draft.date < CalendarDate.parse(Limits.firstDate))
        TransactionProblem.dateTooOld,
      if (note.runes.length > Limits.noteLength) TransactionProblem.noteTooLong,
    };
```

`DraftCubit`, the base of every form, knows only two things: that saving takes a moment, and that it can fail.

```dart
  Future<void> run(
    Future<Result<void>> Function() change, {
    DraftStatus done = DraftStatus.saved,
    DraftState<D>? next,
  }) async {
    if (state.status != DraftStatus.editing) return; // A second tap.
    emit(state._next(DraftStatus.saving));
    final result = await change();
    if (isClosed) return;
    emit(switch (result) {
      Ok() => next ?? state._next(done),
      Err(:final failure) => state._next(DraftStatus.editing, failure: failure),
    });
  }
```

`next` is for "Save and add another": the form goes on with an empty draft and never says "saved", because "saved" closes the page.

## Data flow 2: every screen updates by itself

After saving, nobody tells the dashboard to reload. It watches the database:

```mermaid
sequenceDiagram
  participant db as Database
  participant repo as DashboardRepository
  participant cubit as DashboardCubit
  participant page as DashboardPage
  cubit->>repo: watch(month)
  repo->>db: read all figures in one database transaction
  db-->>repo: rows
  repo-->>cubit: DashboardData
  cubit-->>page: state
  Note over db: an entry is saved on another screen
  db->>repo: "the table transactions changed"
  repo->>db: read all figures again
  repo-->>cubit: DashboardData
  cubit-->>page: state, if anything is different
```

- **All figures come from one moment.** With a separate query for each figure, the balance could already include an entry that the monthly spending still misses. `watchTogether` in `app_database.dart` reads them together.
- **Each page listens to its own tables.** Drift gives one shared stream to everybody with the same SQL text, whatever tables they name. So `watchTogether` writes the names of the tables into the text. Without that, a page could follow the tables of another page and miss its own changes.
- **Cubits compare states.** If a change does not concern the month shown, the new state equals the old one and nothing is drawn again.
- **Long lists grow.** A list watches its newest 50 entries. Scrolling to the end asks for 50 more. The list is therefore always right, also after an edit in the middle. The price is that all loaded rows are read again after a change ([times](database-design.md#speed)).

From the table to the screen, an entry changes its form three times:

| Form | Where | Example |
|---|---|---|
| `TransactionRow` | Data layer | `amountMinor: 25000`, `occurredOn: '2026-12-24'` |
| `Transaction` | Domain | `Money(25000)`, `CalendarDate(2026, 12, 24)` |
| Text | Widget | "₹250.00", "24 Dec 2026" |

## Data flow 3: a budget warning

```mermaid
sequenceDiagram
  participant db as Database
  participant check as CheckBudgetAlerts
  participant repo as BudgetRepository
  participant jobs as AppJobs
  db->>repo: "the table transactions changed"
  repo-->>check: budgets of the current month
  check->>repo: recordAlert(budget, month, 80 or 100)
  alt not given yet in this month
    repo-->>check: Ok(true)
    check-->>jobs: the warning
    jobs->>jobs: message in the app, and a notification
  else already given
    repo-->>check: Ok(false)
  end
```

The table of warnings decides, not the memory of the app. So a restart, or an expense that is deleted and added again, cannot repeat a warning. One purchase that passes both limits gives only the warning for 100%.

## Data flow 4: coming back to a locked app

```mermaid
sequenceDiagram
  actor user as User
  participant gate as AppLockGate
  participant cubit as AppLockCubit
  participant lock as AppLock
  participant store as SecureLockStore
  user->>gate: leaves the app
  gate->>cubit: leave(), remembers the time
  user->>gate: comes back after two minutes
  gate->>cubit: comeBack()
  cubit-->>gate: state "locked"
  gate-->>user: covers the app, which stays as it is below
  user->>cubit: enters the PIN
  cubit->>lock: check(pin)
  lock->>store: count the attempt first
  lock->>lock: compare, in another isolate
  alt right
    lock->>store: count is 0 again
    lock-->>cubit: PinRight
    cubit-->>gate: state "open", the form is still there
  else wrong
    lock-->>cubit: PinWrong(until)
    cubit-->>user: "Wrong PIN", or how long to wait
  end
```

The lock is not a route, because a route could be left with the back button or a link. While the app is covered it is not drawn, not read aloud, and gets no key and no tap.

## BLoCs and Cubits

**Cubit is the default.** The page calls a function, and the Cubit sends a new state. **Bloc is used once,** for the list of transactions. Its search needs events, because each new letter has to cancel the search that is still running. `bloc_concurrency` does that with one word, `restartable()`.

| Name | Screen | When |
|---|---|---|
| `SettingsCubit` | Whole app: theme, first day of the month | M3 |
| `DashboardCubit` | Dashboard | M4 |
| `TransactionsBloc` | List with search and filters | M4 |
| `TransactionFormCubit` | Add, edit, delete | M4 |
| `AccountsCubit`, `AccountHistoryCubit`, `AccountFormCubit`, `CorrectBalanceCubit` | Accounts | M4 |
| `CategoriesCubit`, `CategoryFormCubit` | Categories | M4 |
| `BudgetsCubit`, `BudgetHistoryCubit`, `BudgetFormCubit` | Budgets | M5 |
| `RecurringCubit`, `RecurringFormCubit` | Recurring transactions | M5 |
| `GoalsCubit`, `GoalDetailCubit`, `GoalFormCubit`, `ContributionFormCubit` | Goals | M5 |
| `ReportsCubit` | Reports | M5 |
| `AppLockCubit` | Whole app: locked or not | M6 |
| `BackupCubit`, `ImportCubit` | Backup, restore, export and import | M6 |

The Cubits of pages that show data extend `WatchCubit`, and those of forms extend `DraftCubit`. So most of them have only the few lines that are special for their page.

**How a page gets its Cubit:** the route table creates it when the page opens and closes it with the page. `provideDependencies` in `injection.dart` puts the repositories and use cases above the router, and the route table takes them from there. So only two files know `get_it`, and a test can start any page with other parts.

**Undo:** the form deletes the entry, closes, and leaves a message with "Undo" on the page below. Undo saves the same entry again. The message stays for 8 seconds, and with a screen reader until it is closed.

One screen has one Cubit. No Cubit knows another one. If two screens need the same data, both watch the same repository.

Reminders and budget warnings have no screen, so they have no Cubit. `app_jobs.dart` watches the recurring transactions and the reminder time, and plans all reminders again after each change. Saving, deleting and restoring a backup therefore cannot forget them.

## Errors

A problem that can happen on a good day is a value, not an exception. The compiler then makes sure that it is handled.

| What happened | `Failure` | The user sees |
|---|---|---|
| A field is empty or wrong | `InvalidInput` | A text beside the field |
| The name is taken (SQLite code 2067) | `AlreadyExists` | "This name is already used" |
| The record is needed elsewhere (1811) | `StillInUse` | What uses it, and the offer to archive |
| The phone is full (13) | `StorageFull` | "Your phone has no space left. Nothing was changed" |
| Any other database error | `StorageFailed` | "This could not be saved. Nothing was changed" |
| A chosen file is no backup, is damaged, or has a password | `BadFile` | One text for each reason |
| The secure storage does not take the PIN | `PinNotStored` | "This phone could not store the PIN safely. Nothing was changed" |

```dart
Future<Result<T>> guard<T>(Future<T> Function() write) async {
  try {
    return Ok(await write());
  } on FileSystemException catch (error, stack) {
    final code = error.osError?.errorCode;
    log('File error $code', stackTrace: stack);
    return Err(code == 28 ? const StorageFull() : const StorageFailed());
  } on Exception catch (error, stack) {
    final cause = _unwrap(error);
    final code = cause is SqliteException ? cause.extendedResultCode : null;
    log('Database error $code', stackTrace: stack);
    return Err(switch (code) {
      13 => const StorageFull(), // SQLITE_FULL
      2067 => const AlreadyExists(), // SQLITE_CONSTRAINT_UNIQUE
      1811 => const StillInUse(), // ON DELETE RESTRICT
      _ => const StorageFailed(),
    });
  }
}
```

- `_unwrap` finds the error of SQLite itself. The background isolate puts it in a wrapper. So does a database transaction that SQLite has already taken back, which is what happens on a full phone. A test with a full database showed the second case.
- `Failure` is a sealed class, and `failure_text.dart` has a `switch` without `default`. A new failure without a text does not compile.
- The log contains the error number only. The full message could include a note or an amount.
- A bug in the code is not turned into a `Failure`. It reaches the handler in `bootstrap.dart`, and the screen shows its error state. Hiding it would only make it harder to find.

## Services

A service hides one plugin behind a small interface. Tests replace it with a fake, because a plugin needs a real phone. The interface has a file of its own, so a use case can import it without the plugin.

| Interface | Hides | When |
|---|---|---|
| `PhotoStore` | `image_picker` and the photo files | M4 |
| `Notifications` | `flutter_local_notifications` and `timezone` | M5 |
| `SecureStore` | `flutter_secure_storage` | M6 |
| `PhoneLock` | `local_auth`: fingerprint, face, and the phone's own screen lock | M6 |
| `ScreenPrivacy` | A few lines in `MainActivity.kt` that hide the app in the list of recent apps | M6 |
| `FileDialog` | `flutter_file_dialog` | M6 |

## Start of the app

1. `bootstrap()` installs the handler for unexpected errors.
2. It opens the services of the phone, then the database. If the version is old, it makes a copy and migrates.
3. `injection.dart` connects interfaces and implementations.
4. It reads the settings and the lock. The app is shown, and if there is a PIN, the lock covers it from the first picture on.
5. After the first frame, the app deletes photo files that no entry uses any more and what an interrupted backup has left behind. It also creates recurring entries that are due and plans the reminders. It creates due entries again when it comes back to the front, and after a restore.

If step 2 fails, a page explains the problem and offers "Try again". It offers no copy of the data, because that would be a way around the app lock. The app never deletes the data and never starts with an empty database instead.

There is **no work in the background.** Android and the phone makers limit it, and it would need extra permissions. Recurring entries are created at the next start with their correct dates, so the result is the same.

## Navigation

| Tab | Shows | When |
|---|---|---|
| Home | Dashboard | M4 |
| Transactions | List, search, filters | M4 |
| Plan | Budgets, goals, recurring transactions | M5 |
| Reports | Reports | M5 |
| Accounts | Accounts, balances, history | M4 |

| Route | Page |
|---|---|
| `/home`, `/transactions`, `/plan`, `/reports`, `/accounts` | The five tabs. Each keeps its place |
| `/transactions?category=…&from=…&until=…` | The list with filters. The dashboard uses it when a category is tapped |
| `/transactions/new`, `/transactions/:id` | The form, over the tabs |
| `/accounts/:id`, `/accounts/:id/balance` | History of one account, and the form to correct its balance |
| `/plan?show=recurring`, `/plan?show=goals` | The Plan tab with another part open |
| `/plan/budgets/:id` | The last 12 months of a budget |
| `/plan/goals/:id`, `/plan/goals/:id/add` | One goal, and the form for a contribution |
| `/plan/recurring/:id` | The form of a recurring transaction. There is no page in between |
| `…/new`, `…/:id/edit` | The forms for accounts, categories, budgets, goals and recurring transactions |
| `/settings`, `/settings/categories`, `/settings/security`, `/settings/backup`, `/settings/backup/import` | Settings, opened with the gear button |

The add button is on every tab. "Manage categories" is also inside the category picker, where people miss a category. A page gets an id and never a whole object, so it always shows the stored state.

## Decisions

| Decision | Instead of | Reason | Price |
|---|---|---|---|
| Three layers in each feature | BLoCs that call the database | Rules are tested without a screen | More files, one mapper for each entity |
| Balances are calculated | A stored balance | Cannot be wrong after an edit | Adds up all entries, about 4 ms for 10,000 |
| Screens watch the database | Reloading after each save | Nobody can forget to reload | The query runs again after every change |
| All SQL in `core/database/` | SQL inside each feature | Reports need tables of several features | One folder that many features depend on |
| `Result` for expected problems | Exceptions | The compiler checks that they are handled | A `switch` at each call |
| `get_it` only in `injection.dart` and `bootstrap.dart` | `get_it` everywhere | Every class shows in its constructor what it needs | A few more parameters |
| Undo saves the entry again | A "deleted" mark on each row | No query can forget to leave deleted rows out | Undo ends when the message disappears |
| One base class for all forms, and one for all pages with live data | The same code in each Cubit | A second tap, a failed read and lost text are handled in one place | Two classes with a type parameter to understand first |
| Reports compare a running month with the whole month before, and say so | Comparing the same number of days | Rent and salary come on fixed days, so half a month is not half of the money | The percentage means little on the 2nd of a month. The words "so far" and "the whole of" are always there |
| The lock lies over the app | A lock page in the router | No link and no back button gets around it, and a half-filled form survives | The gate has to handle the back button, the keyboard and screen readers itself |
| Slow work on files runs in another isolate | Doing it at once | The screen keeps moving while a backup is packed | The function may only use plain values. An open database cannot travel along |
| Use cases only for rules | One for every action | Less code that only passes a call on | Two kinds of calls in a BLoC, and one rule to explain it |

## What was tried out

The path of data flow 1 was built once as a trial, with the planned packages and Flutter 3.50.2. It covered the form, Cubit, use case, repository, SQLite and the list. Its 16 tests passed, and `flutter analyze` reported no errors or warnings. 

The trial is not in the repository. Since M4 the app itself is the proof, and the Dart code in this document is copied from it. Nothing has run on a phone yet.
