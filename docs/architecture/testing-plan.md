# Testing plan

How SpendWise proves that it works. One idea is behind everything here: **test each thing at the lowest level that can prove it.** A rule about months needs no screen. A test without a screen is faster, and it says more clearly what is broken.

## Levels

| Level | Proves | How |
|---|---|---|
| Unit | Calculations and rules | Plain Dart, no Flutter |
| Database | Tables refuse wrong rows, queries add up correctly, migrations keep the data | Real SQLite in memory |
| Repository | An entity is saved and read back unchanged, and an error becomes the right `Failure` | Real SQLite in memory |
| BLoC | The right states follow each action | `bloc_test` with small fakes |
| Widget | A page shows each state, sends the right action, and is usable with a screen reader | `flutter_test` |
| Integration | The most important paths work from the button to the database | `integration_test` on an emulator or a phone. So far on Linux, with the real database file and without a network |

The database is never replaced by a fake. A fake database would accept rows that the real one refuses, so such a test would prove nothing.

## The scenarios from the brief

| Scenario | What is checked | Levels | When |
|---|---|---|---|
| Adding income | Balance and monthly income rise by the amount | Unit, repository, integration | M4 |
| Adding expenses | Balance falls, spending rises. A refund does the opposite | Unit, repository, integration | M4 |
| Editing transactions | Any field changes, the type too. Balances are as if the entry had always been like that | Database, repository | M4 |
| Deleting transactions | The effect is gone. Undo brings back the same entry, with photos | Repository, BLoC, widget | M4 |
| Transferring money | Two balances change, no total changes | Database, repository | M4 |
| Budget calculations | Limits by month, 80% and 100%, refunds, month start days | Unit, database | M5 |
| Recurring payments | No entry twice, none missing, month ends, leap years, wrong clock | Unit, database | M5 |
| Monthly reports | Every figure equals the sum of its entries. First and last day of the month | Unit, database | M5 |
| Offline operation | The app has no internet permission, and the integration test runs in flight mode | Integration, check of the release file | M4, M6 |
| Database migrations | Every old version can become the newest, with all data | Database | M5 |

Each rule in the [requirements](requirements.md) gets at least one test. Its name starts with the ID, for example `B3: undo brings back the photos`. Searching for `B3` then shows what is tested.

## Money

Three kinds of tests protect the calculations:

1. **Known answers.** Small examples that a person can check, for example: an opening balance of ₹1,000, an expense of ₹250 and a refund of ₹50 leave ₹800.
2. **A second calculation.** The dashboard and the report of a month are two separate calculations too, and a test compares them with random entries. Random entries are added, changed and deleted, thousands of times. A very simple loop in the test calculates the balances again, without the app's code. Both must agree. The random numbers start from a fixed value, so a failure can be repeated.
3. **Rules that always hold.** Total balance = all opening balances + income − spending. A transfer never changes the total.

## Time

No rule reads the clock by itself. It receives the current time, and a test can choose it: the 31st, a leap year, New Year's Eve, a clock that was moved back. Without this, some tests would only fail on the last day of a month.

## Migrations

Drift stores the structure of every version in the repository. The tests start with an old version, fill it with rows, migrate it, and compare the result with a new database. Then they check balances, photos and settings. This runs for every pair of old and new version. In M5, the app itself also opened a version 1 file with 141 entries: all rows were the same afterwards, and the copy of the old file was there.

## Accessibility and texts

- Flutter's own checks for labels and touch areas run on every page, in light and dark theme. The contrast is calculated from the colours themselves.
- Every page is also drawn with 200% text on a narrow screen. Text that does not fit makes the test fail.
- A test language puts brackets around every text. A text without brackets on a page was written directly in the code.

## App lock, backup and import

- **Lock.** The tests move the clock: after wrong attempts, during a wait, back and forward, and after a restart in the middle of a wait. The whole app is locked and unlocked with a half-filled form below, and the back button must not reach that form.
- **Backup.** Two complete sides, "old phone" and "new phone", each with its own database and photos. After a restore, every row of every table is the same. Damaged, cut off, foreign, newer and manipulated files are all refused, and afterwards every row is compared again.
- **Erase.** The test searches the remaining files byte by byte for a name that was stored before.
- **Import.** Notes with quotes, line breaks, formulas, Hindi and emoji come back exactly as they were.

## Speed

`integration_test/speed_test.dart` fills a separate file with 10,000 entries of three years and opens the pages of the real app. It fails if a page needs more than two seconds. The results on a Linux server, in a profile build, which is as fast as a release:

| Action | Time |
|---|---|
| Start until the figures are there | 136 ms |
| Open the list | 74 ms |
| Search, of which 300 ms are waiting for the next letter | 324 ms |
| Open the reports | 96 ms |
| Open the accounts | 42 ms |

In a unit test on the same server, with the same number of entries: export 370 ms, preview of an import 460 ms, adding all of it 346 ms, backup with a password 290 ms, reading and checking it 146 ms, restore 82 ms.

With a phone connected, this measures the real thing:

```bash
flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/speed_test.dart
```

## Structure

A small test reads the imports of all files and compares them with the [import rules](architecture.md#folders). Nobody has to remember them.

## Before a milestone is finished

```bash
flutter analyze
```

```bash
flutter test
```

With FVM, both start with `fvm`, for example `fvm flutter test`. A milestone is finished when both pass without errors or important warnings, and the progress tracker lists what was run.

## What these tests cannot show

A computer has no fingerprint reader, no camera and no battery saver. These points are checked by hand on a real phone, before each release:

| Point | When |
|---|---|
| Take a photo, choose one from the gallery, open an entry without its photo file | M4 |
| A reminder arrives, also after a restart of the phone and with the app closed | M5 |
| Budget warning as a notification | M5 |
| Fingerprint and face, right and wrong | M6 |
| Recent-apps view and lock screen hide the content | M6 |
| Backup saved to the phone and to a cloud folder, then restored on a second phone | M6 |
| TalkBack through the main path: add, find, edit, delete | M4, M6 |
| [Speed limits](requirements.md#speed-limits) with 10,000 entries | M6 |

## What was already tried

For the architecture, two throwaway projects were built and tested. They are not in this repository.

| Project | Result |
|---|---|
| Database: tables, queries, budgets, recurring entries, migration, backup and restore | 91 tests passed ([details](database-design.md#what-was-tested)) |
| One complete path with the planned packages: form, Cubit, use case, repository, SQLite, list | 16 tests passed ([details](architecture.md#what-was-tried-out)) |

These tests became the first ones of the app in M3 to M6.
