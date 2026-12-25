# Database design

SpendWise keeps all its data in one SQLite file on the phone. The app reaches it through Drift, a Dart package that checks every query while the app is being built.

This design was tried out before it was written down. A throwaway project with the same tables passed 91 tests on SQLite 3.55.0 ([results](#what-was-tested)). That project is not part of this repository. Milestone 3 turns the design into app code.

## The ideas behind it

1. **The database refuses wrong data.** A form can have a bug. A rule inside the table still holds.
2. **Balances, totals and progress are calculated, never stored.** So an edit or a delete needs no correction step, and no figure can be out of date.
3. **A transfer is one row with two accounts.** It cannot be half saved.
4. **Two views hold the two important definitions:** how an entry changes a balance, and what counts as income or spending. No screen has its own version.
5. **The past is not rewritten.** A budget limit has a start month. Deleting a recurring transaction keeps its entries.

The price of idea 2 is that the database adds up all entries for each balance. With 10,000 entries that took 4 milliseconds in the test, so a stored balance would solve a problem that does not exist.

## Picture of the tables

```mermaid
erDiagram
  accounts ||--o{ transactions : "from or to"
  categories |o--o{ transactions : "groups"
  transactions ||--o{ transaction_photos : "has"
  recurring_transactions |o--o{ transactions : "creates"
  accounts ||--o{ recurring_transactions : "from or to"
  categories |o--o{ recurring_transactions : "groups"
  categories |o--o| budgets : "is limited by"
  budgets ||--o{ budget_limits : "has"
  budgets ||--o{ budget_alerts : "has sent"
  accounts |o--o{ savings_goals : "holds the money of"
  savings_goals ||--o{ goal_contributions : "without account"
  savings_goals |o--o{ transactions : "transfers for the goal"
```

`app_settings` has a single row and no relationship.

| Entity in the brief | Table | Since version |
|---|---|---|
| Account | `accounts` | 1 |
| Category | `categories` | 1 |
| Transaction | `transactions`, `transaction_photos` | 1 |
| AppSettings | `app_settings` | 1 |
| Budget | `budgets`, `budget_limits`, `budget_alerts` | 2 |
| RecurringTransaction | `recurring_transactions` | 2 |
| SavingsGoal | `savings_goals` | 2 |
| GoalContribution | `goal_contributions`, and transfers marked with `goal_id` | 2 |

Version 1 came with M3 and M4. Version 2 came with M5 and is a real migration. Version 3 came with M6 and adds one column.

## Tables

Every table is `STRICT`: SQLite then refuses a text in a number column instead of storing it. In the Drift file each table also ends with the name of its Dart row class, for example `AS AccountRow`.

These columns mean the same in every table:

| Column | Meaning |
|---|---|
| `id` | A random UUID made by the app. Two phones can never create the same one, which keeps later sync possible |
| `…_minor` | An amount in whole paise |
| `…_on` | A calendar day such as `2026-12-24` |
| `month` | A month such as `2026-12`, named after the calendar month it starts in |
| `…_at` | A moment, as milliseconds since 1970 in UTC |
| `archived_at` | Empty means active |

### Accounts

```sql
CREATE TABLE accounts (
  id TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL CHECK (name = trim(name) AND length(name) BETWEEN 1 AND 40),
  type TEXT NOT NULL CHECK (type IN ('cash', 'bank', 'savings', 'credit_card', 'loan')),
  currency_code TEXT NOT NULL CHECK (currency_code GLOB '[A-Z][A-Z][A-Z]'),
  opening_balance_minor INTEGER NOT NULL
    CHECK (opening_balance_minor BETWEEN -999999999999 AND 999999999999),
  archived_at INTEGER,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
) STRICT;

CREATE UNIQUE INDEX accounts_active_name
  ON accounts (name COLLATE NOCASE) WHERE archived_at IS NULL;
```

- The type decides whether a balance is money or a debt. A loan of ₹50,000 has the opening balance `-5000000`.
- The unique index covers active accounts only, so the name of an archived account can be used again.

### Categories

```sql
CREATE TABLE categories (
  id TEXT NOT NULL PRIMARY KEY,
  kind TEXT NOT NULL CHECK (kind IN ('income', 'expense')),
  name TEXT NOT NULL CHECK (name = trim(name) AND length(name) BETWEEN 1 AND 40),
  icon TEXT NOT NULL,
  color TEXT NOT NULL,
  archived_at INTEGER,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  UNIQUE (id, kind)
) STRICT;

CREATE UNIQUE INDEX categories_active_name
  ON categories (kind, name COLLATE NOCASE) WHERE archived_at IS NULL;
```

- `icon` and `color` are names such as `food` and `orange`. The theme decides what they look like in light and dark mode.
- Two categories named "Balance correction" are created with the database and have fixed ids, one for income and one for expenses.
- `UNIQUE (id, kind)` looks unnecessary, because `id` is unique already. The other tables need it to point at a category *and* its kind.

### Transactions

```sql
CREATE TABLE transactions (
  id TEXT NOT NULL PRIMARY KEY,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense', 'refund', 'transfer')),
  amount_minor INTEGER NOT NULL CHECK (amount_minor BETWEEN 1 AND 999999999999),
  occurred_on TEXT NOT NULL
    CHECK (occurred_on IS date(occurred_on) AND occurred_on >= '2000-01-01'),
  account_id TEXT NOT NULL REFERENCES accounts (id) ON DELETE RESTRICT,
  to_account_id TEXT REFERENCES accounts (id) ON DELETE RESTRICT,
  category_id TEXT,
  category_kind TEXT GENERATED ALWAYS AS (
    CASE type WHEN 'transfer' THEN NULL WHEN 'income' THEN 'income' ELSE 'expense' END
  ) VIRTUAL,
  note TEXT NOT NULL DEFAULT '' CHECK (length(note) <= 500),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  -- the next three since version 2:
  recurring_due_on TEXT,
  recurring_id TEXT REFERENCES recurring_transactions (id) ON DELETE SET NULL
    CHECK (recurring_id IS NULL OR recurring_due_on IS NOT NULL),
  goal_id TEXT REFERENCES savings_goals (id) ON DELETE SET NULL
    CHECK (goal_id IS NULL OR type = 'transfer'),
  CHECK ((type = 'transfer') = (to_account_id IS NOT NULL)),
  CHECK ((type = 'transfer') = (category_id IS NULL)),
  CHECK (to_account_id IS NOT account_id),
  FOREIGN KEY (category_id, category_kind) REFERENCES categories (id, kind) ON DELETE RESTRICT
) STRICT;

CREATE INDEX transactions_by_date ON transactions (occurred_on, created_at, id);

CREATE UNIQUE INDEX transactions_once_per_due_date
  ON transactions (recurring_id, recurring_due_on) WHERE recurring_id IS NOT NULL;
```

- **Amounts are always positive.** The type gives the direction, so "minus" cannot be forgotten or typed twice.
- **`category_kind` is worked out by SQLite from the type.** Together with the foreign key, it makes the database refuse a salary in the category "Food".
- The three checks at the end say: a transfer has a second account and no category, everything else has a category and no second account, and the two accounts differ.
- `recurring_due_on` stays when the recurring transaction is deleted. The entry still shows that it was created automatically.
- `created_at` puts entries of the same day in the order in which they were added.

### Photos

```sql
CREATE TABLE transaction_photos (
  transaction_id TEXT NOT NULL REFERENCES transactions (id) ON DELETE CASCADE,
  position INTEGER NOT NULL CHECK (position BETWEEN 0 AND 4),
  file_name TEXT NOT NULL UNIQUE CHECK (file_name NOT GLOB '*[/\]*'),
  PRIMARY KEY (transaction_id, position)
) STRICT;
```

The picture itself is a file. The table stores only its name, because the full path can change, for example when iOS updates the app.

### Settings

```sql
CREATE TABLE app_settings (
  id INTEGER NOT NULL PRIMARY KEY CHECK (id = 1),
  month_start_day INTEGER NOT NULL DEFAULT 1 CHECK (month_start_day BETWEEN 1 AND 28),
  week_start_day INTEGER NOT NULL DEFAULT 1 CHECK (week_start_day BETWEEN 1 AND 7),
  theme TEXT NOT NULL DEFAULT 'system' CHECK (theme IN ('system', 'light', 'dark')),
  updated_at INTEGER NOT NULL,
  -- since version 2:
  reminder_minute INTEGER NOT NULL DEFAULT 540 CHECK (reminder_minute BETWEEN 0 AND 1439),
  -- since version 3:
  last_backup_at INTEGER
) STRICT;
```

The check `id = 1` allows exactly one row. The PIN is not here. It belongs in the phone's secure storage ([details](security-and-backup.md#app-lock)).

### The two definitions

```sql
CREATE VIEW account_movements AS
  SELECT id AS transaction_id, account_id, occurred_on, created_at,
         CASE WHEN type IN ('income', 'refund') THEN amount_minor ELSE -amount_minor END
           AS delta_minor
    FROM transactions
  UNION ALL
  SELECT id, to_account_id, occurred_on, created_at, amount_minor
    FROM transactions WHERE to_account_id IS NOT NULL;

CREATE VIEW report_entries AS
  SELECT id AS transaction_id, occurred_on, account_id, category_id, category_kind AS kind,
         CASE type WHEN 'refund' THEN -amount_minor ELSE amount_minor END AS amount_minor
    FROM transactions WHERE type <> 'transfer';
```

A transfer appears twice in the first view, once for each account, and never in the second. This is the whole reason why transfers change balances and no totals.

### Budgets

```sql
CREATE TABLE budgets (
  id TEXT NOT NULL PRIMARY KEY,
  category_id TEXT UNIQUE,
  category_kind TEXT GENERATED ALWAYS AS (
    CASE WHEN category_id IS NOT NULL THEN 'expense' END
  ) VIRTUAL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  FOREIGN KEY (category_id, category_kind) REFERENCES categories (id, kind) ON DELETE RESTRICT
) STRICT;

CREATE UNIQUE INDEX budgets_one_overall ON budgets ((category_id IS NULL))
  WHERE category_id IS NULL;

CREATE TABLE budget_limits (
  budget_id TEXT NOT NULL REFERENCES budgets (id) ON DELETE CASCADE,
  month TEXT NOT NULL CHECK (month || '-01' IS date(month || '-01')),
  only_this_month INTEGER NOT NULL CHECK (only_this_month IN (0, 1)),
  limit_minor INTEGER CHECK (limit_minor BETWEEN 1 AND 999999999999),
  PRIMARY KEY (budget_id, month, only_this_month),
  CHECK (only_this_month = 0 OR limit_minor IS NOT NULL)
) STRICT;

CREATE TABLE budget_alerts (
  budget_id TEXT NOT NULL REFERENCES budgets (id) ON DELETE CASCADE,
  month TEXT NOT NULL CHECK (month || '-01' IS date(month || '-01')),
  threshold INTEGER NOT NULL CHECK (threshold IN (80, 100)),
  PRIMARY KEY (budget_id, month, threshold)
) STRICT;
```

- A budget without a category is the overall budget. `UNIQUE` treats two empty values as different, so the overall budget needs its own index to stay the only one.
- A row in `budget_limits` says "from this month on" (`0`) or "only this month" (`1`). An empty limit means "no budget from this month on".
- `budget_alerts` remembers which warning was sent. A second one for the same month is refused by the primary key.

Example: ₹150 from January, ₹300 from March, and ₹500 only in April.

| Month | January | February | March | April | May |
|---|---|---|---|---|---|
| Limit | ₹150 | ₹150 | ₹300 | ₹500 | ₹300 |

### Recurring transactions

```sql
CREATE TABLE recurring_transactions (
  id TEXT NOT NULL PRIMARY KEY,
  type TEXT NOT NULL CHECK (type IN ('income', 'expense', 'transfer')),
  amount_minor INTEGER NOT NULL CHECK (amount_minor BETWEEN 1 AND 999999999999),
  account_id TEXT NOT NULL REFERENCES accounts (id) ON DELETE RESTRICT,
  to_account_id TEXT REFERENCES accounts (id) ON DELETE RESTRICT,
  category_id TEXT,
  category_kind TEXT GENERATED ALWAYS AS (
    CASE type WHEN 'transfer' THEN NULL ELSE type END
  ) VIRTUAL,
  note TEXT NOT NULL DEFAULT '' CHECK (length(note) <= 500),
  frequency TEXT NOT NULL CHECK (frequency IN ('daily', 'weekly', 'monthly', 'yearly')),
  start_on TEXT NOT NULL
    CHECK (start_on IS date(start_on) AND start_on >= '2000-01-01'),
  end_on TEXT CHECK (end_on IS date(end_on) AND end_on >= start_on),
  next_due_on TEXT CHECK (next_due_on IS date(next_due_on)),
  remind INTEGER NOT NULL DEFAULT 0 CHECK (remind IN (0, 1)),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  CHECK ((type = 'transfer') = (to_account_id IS NOT NULL)),
  CHECK ((type = 'transfer') = (category_id IS NULL)),
  CHECK (to_account_id IS NOT account_id),
  FOREIGN KEY (category_id, category_kind) REFERENCES categories (id, kind) ON DELETE RESTRICT
) STRICT;
```

- `next_due_on` is the first due date that has not been created yet. Empty means finished.
- The index `transactions_once_per_due_date` above is the safety net: the same recurring transaction cannot create two entries for one due date, even if the code tries.

### Savings goals

```sql
CREATE TABLE savings_goals (
  id TEXT NOT NULL PRIMARY KEY,
  name TEXT NOT NULL CHECK (name = trim(name) AND length(name) BETWEEN 1 AND 40),
  target_minor INTEGER NOT NULL CHECK (target_minor BETWEEN 1 AND 999999999999),
  target_on TEXT CHECK (target_on IS date(target_on)),
  account_id TEXT REFERENCES accounts (id) ON DELETE RESTRICT,
  archived_at INTEGER,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
) STRICT;

CREATE TABLE goal_contributions (
  id TEXT NOT NULL PRIMARY KEY,
  goal_id TEXT NOT NULL REFERENCES savings_goals (id) ON DELETE CASCADE,
  amount_minor INTEGER NOT NULL CHECK (amount_minor BETWEEN 1 AND 999999999999),
  contributed_on TEXT NOT NULL
    CHECK (contributed_on IS date(contributed_on) AND contributed_on >= '2000-01-01'),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
) STRICT;

CREATE VIEW goal_movements AS
  SELECT goal_id, id, contributed_on, created_at, amount_minor, 0 AS is_transfer
    FROM goal_contributions
  UNION ALL
  SELECT goal_id, id, occurred_on, created_at, amount_minor, 1
    FROM transactions WHERE goal_id IS NOT NULL;
```

If a goal is linked to an account, a contribution is a normal transfer that carries the goal's `goal_id`. Money is then counted once. Only goals without an account use `goal_contributions`. The view joins both kinds for the progress and the list.

## What happens when something is deleted

| Deleted | Effect on others | Why |
|---|---|---|
| Account or category in use | **Refused** | Old reports would lose their entries. The app offers to archive instead |
| Transaction | Its photo rows go too | They mean nothing without it. The files are removed at the next start, so Undo can still find them |
| Recurring transaction | Its entries stay, the link becomes empty | They really happened |
| Budget | Its limits and sent warnings go too | They belong to it. The app itself only ends a budget, so its history stays |
| Goal | Its transfers stay, the link becomes empty. Contributions without an account go too | A transfer is real money that moved |

## Rules the database cannot check

These rules need the current date, a wider view or a sentence for the user. The app checks them.

| Rule | Why not in the table |
|---|---|
| No date in the future | A table rule must give the same answer every day, so SQLite refuses to use "today" in it |
| A budget limit changes from the current month on, never before | It needs the current date too |
| New entries use active accounts and categories only | Old entries must keep archived ones |
| Nothing is archived while a budget, goal or recurring transaction uses it | The message has to name what is in the way |
| A contribution goes to the account linked to the goal | The link can change later, and old transfers stay right |
| A clear message for each problem | The database can only say no |

## Indexes

An index makes some reads faster and every save a little slower. So each one needs a reason.

| Index | Reason |
|---|---|
| `transactions_by_date` | Speed. Lists and all reports read a range of days |
| `accounts_active_name`, `categories_active_name` | Rule: no two active ones with the same name |
| `budgets_one_overall` | Rule: one overall budget |
| `transactions_once_per_due_date` | Rule: no recurring entry twice |

**Not added: indexes on account and category.** They look obvious, so they were measured. With 10,000 entries they saved at most about 2 milliseconds, and the file grew by a quarter. With 50,000 entries SQLite sometimes chose the wrong one: the list of a busy account took 38 milliseconds with the index and 0.7 without it. Only a rarely used account was faster, 0.4 instead of 36. If M6 finds a slow screen on a real phone, a small migration can still add one.

## Dates and time

| Question | Answer |
|---|---|
| Why is a day a text? | An entry belongs to a day, not to a moment. A moment stored in India can show the day before in London. A text such as `2026-12-24` cannot shift, and it sorts correctly |
| How is a period read? | `occurred_on >= first day AND occurred_on < first day of the next period`. No entry is missed or counted twice |
| Who knows when a month starts? | One Dart function. SQL adds up days, and Dart puts days into weeks, months and years. The rule exists in one place |
| How is the 31st handled? | Every date is counted from the first one: 31 January, 28 February, 31 March. Counting from the date before would give 28 March |

## Money and currency

- Every amount is a whole number of paise in a 64-bit integer. ₹0.10 has no exact form in floating point, so `double` is never used to calculate or print money. Only the height of a chart bar is a `double`, because the chart package asks for one.
- SQL only adds. The single division, for percentages, happens last in one Dart function and uses whole numbers.
- One entry can be up to ₹9,99,99,99,999.99. Nine million entries of that size still fit into the total.
- Each account stores its currency code, `INR` for now. If a second currency comes, a transfer also needs the amount that arrives, and every total needs an exchange rate. That is a new feature with its own migration.

## Opening the database

| Setting | Why |
|---|---|
| Background isolate | Queries run beside the work of the screen and do not hold it up |
| `journal_mode = WAL` | Reading and writing do not block each other |
| `synchronous = FULL` | An entry that was reported as saved survives a power cut |
| `busy_timeout = 5000` | Waits up to five seconds instead of failing when the file is in use |
| `foreign_keys = ON` | SQLite ignores foreign keys unless each connection turns them on |

Every change is one database transaction: all of it is stored, or nothing.

The **first start** is one too: tables, the first account, the first categories and the version number. Drift alone creates the tables one by one and stores the version last. A test cut that off in the middle, and every later start failed, because half of the tables already existed. Now the next start simply begins again.

## Migrations

| Version | Milestone | Content |
|---|---|---|
| 1 | M3, M4 | Accounts, categories, transactions, photos, settings, two views |
| 2 | M5 | Budgets, recurring transactions, goals, four new columns |
| 3 | M6 | `app_settings.last_backup_at`, so the backup page can show the date of the last backup |

Rules:

1. A finished version is never changed. A new version adds one step.
2. Drift stores a snapshot of every version in the repository and generates code for each step from it. A step therefore keeps working when the tables change again later.
3. Before a migration, the app makes a complete copy of the database with `VACUUM INTO`.
4. Foreign keys are off during the migration and checked for the whole file at its end. Migration and check are one database transaction. If something does not fit, the file stays exactly as it was, and the app says so.
5. A database from a newer app version is refused. There is no way back to an older version.
6. Each step has two tests: the result has exactly the structure of a new database, and real rows from the old version are still correct.

A backup of an older version goes through the same steps, in a copy, before anything is replaced. Tests restore a backup of every version.

The step from version 1 to 2 only adds tables and columns, so no existing row is rewritten. In M5, REA read a file that the app had migrated from version 1. Its tables, indexes and views are the ones in this document ([result](../rea-usage.md#where-spendwise-will-use-it)).

## What was tested

All 91 tests passed on Linux with Drift 2.36.0. On a phone, SQLite is the same version, because the package brings its own copy. Speed and storage differ there.

| Area | Result |
|---|---|
| Wrong data | 50 wrong rows were refused, each for the intended reason. The largest and smallest allowed values were accepted |
| Balances | 2,000 random steps (add, edit, delete, undo) gave the same balances as a separate calculation. After each step, total balance = opening balances + income − spending |
| Periods | All 28 possible month start days gave correct months for 51,156 days, leap years included |
| Budgets | The example above, and raising a limit in June leaves February unchanged |
| Recurring | App closed for three days and opened twice: three entries. Five calls at the same time: three entries. A deleted entry does not return. If one entry fails, none is kept |
| Migration 1 to 2 | Same structure as a new database. Balances, photos and settings survive. If the check at the end fails, the file is unchanged. The first trial had a mistake here: the new version number was already stored, so the second start would have opened a broken database |
| Live figures | While 200 entries were saved, every update was consistent, and the last one matched the final state |
| Backup and restore | `VACUUM INTO` kept every row. Copying the open file directly gave a file without tables. A restore that failed or was stopped halfway changed nothing ([more](security-and-backup.md#backup)) |

To check the tests themselves, three faults were planted: a wrong sign for refunds, a wrong month end, and a period that includes one day too many. The tests found all three.

## Speed

Middle value of repeated runs on a Linux server. A phone is slower, so these numbers show only which design is fast enough. The whole app is measured by [`integration_test/speed_test.dart`](testing-plan.md#speed).

| Read | 10,000 entries | 50,000 entries |
|---|---|---|
| Balances of all accounts | 3.9 ms | 21 ms |
| Income and spending of a month | 0.5 ms | 1.2 ms |
| Month by category | 0.7 ms | 1.6 ms |
| Five years, day by day | 7.5 ms | 52 ms |
| Newest 50 entries | 0.9 ms | 0.8 ms |
| Search with no match | 5.6 ms | 69 ms |
| Account history with running balance | 4.1 ms | 26 ms |
| Save one entry | 0.5 ms | 0.5 ms |
