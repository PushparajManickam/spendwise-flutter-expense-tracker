# Project progress

Last updated: 25 December 2026

| Milestone | Status |
|---|---|
| 1. Research | Finished. The hands-on phone test is still open |
| 2. Architecture | Finished |
| 3. Project foundation | **Finished.** Not yet run on a phone |
| 4. Core features | **Finished.** Not yet run on a phone |
| 5. Advanced features | **Finished.** Not yet run on a phone |
| 6. Production readiness | **Finished**, except what needs a phone or the owner's signing key |
| 7. GitHub | **Finished.** Version 0.1.0. A test on a phone is still open |

SpendWise is inspired by an existing money app, called "the reference app" here. The research about it is private and not part of this repository.

## Open issues

| No. | Issue | Needed before | Who |
|---|---|---|---|
| 1 | Do the 22 hands-on checks of the reference app on a phone | Still helpful, but nothing waits for them | Project owner |
| 2 | Is Flutter 3.50.2 installed through FVM on the PC? See the commands below | The first run on the PC | Project owner |
| 3 | Is the name "SpendWise" free? Which application ID? The ID cannot change after publishing. For now it is `io.github.pushparajmanickam.spendwise` | The first release | Project owner |
| 4 | REA is not tested on Windows | Only if it is to be used there | Both |
| 5 | The signature on REA's npm build record is not verified, because a server is blocked in the cloud environment used so far | Before connecting REA to an AI agent | Project owner |
| 7 | Nothing has run on a phone. The app ran on Linux, and the Android file was built and inspected | **Before anybody relies on the app.** The camera, the gallery, TalkBack, real notifications, fingerprint and face, the list of recent apps, the "Save as" and "Open" dialogs, and the [speed limits](architecture/requirements.md#speed-limits). The [list](architecture/testing-plan.md#what-these-tests-cannot-show) has all points | Project owner |
| 8 | The release file is signed with the debug key. The build is ready for a real key, but only the owner should create and keep it ([how](release.md#the-key)) | The first release in a store | Project owner |
| 9 | No iOS build yet. It needs a Mac | An iOS release | Project owner |
| 10 | Android may close the app while the camera is open, if memory is short. Then the photo and the unsaved form are lost. Saved entries are safe. Not solved in Milestone 6, because it cannot be tested without a phone | After the first run on a phone | Both |
| 11 | The search ignores upper and lower case for A to Z only, not for letters such as É or Я. SQLite does not know more without an extension | A second language | Both |
| 12 | Notifications are tested with a replaced plugin only. The Android file contains everything they need, but no phone has shown one yet | Together with issue 7 | Project owner |

These commands only read the setup:

```powershell
fvm list
```

```powershell
flutter --version
```

```powershell
flutter doctor -v
```

## Decisions

| No. | Decision | Reason |
|---|---|---|
| 1 | REA is not run on the reference app | Its terms of use forbid it. The brief also limits analysis to what we are authorised to inspect |
| 2 | The research uses official sources only | Other people's descriptions of the app's database would get around the same rule |
| 3 | Screenshots of the reference app are not stored | They belong to its maker |
| 4 | REA ran as single commands, not connected to an AI agent | Less to install, and nothing on the system changes |
| 5 | The project is public at [spendwise-flutter-expense-tracker](https://github.com/PushparajManickam/spendwise-flutter-expense-tracker) | The project owner created the repository and asked for the first push |
| 6 | Android first, Indian rupee only, no web version, research stays private | Suggested in Milestone 1. The go-ahead came without changes |
| 7 | Four folders are added to the structure in the brief: `core/database`, `features/security`, `features/backup`, `l10n` | [Folders](architecture/architecture.md#folders) |
| 8 | `dio` and `shared_preferences` are left out | [Packages](architecture/packages.md#left-out) |
| 9 | Deleting one transaction offers Undo and does not ask first | People tap away a question they see every day. Everything that cannot be undone still asks |
| 10 | The database is not encrypted in the first version | [Security](architecture/security-and-backup.md#is-the-database-encrypted) |
| 11 | No work in the background | [Start of the app](architecture/architecture.md#start-of-the-app) |
| 12 | Only the date gets an index for speed. The research had suggested account and category too | [Indexes](architecture/database-design.md#indexes) |
| 13 | The research stays out of this repository. Its Git history starts new, without the earlier local commits | The terms of the reference app restrict what may be published about it, and the earlier commits contain the research |
| 14 | Three tabs until Milestone 5, with an honest "not built yet" | Tabs for budgets and reports appear with their pages |
| 15 | Code that a tool generates is not in the repository | It would hide real changes. The [README](../README.md#run-the-app) has the command. The stored version of the tables is in the repository, because migrations need it |
| 16 | No comparison of pictures in tests | Fonts look slightly different on each system, so such tests fail without a mistake. Tests check sizes, contrast and texts instead |
| 17 | Own colours and the font Anek Latin | [Design system](architecture/design-system.md) |
| 18 | Delete is in the form and not a swipe in the list | A swipe is hidden and happens by accident. One place is enough |
| 19 | Shared base classes for forms and for pages with live data | [Architecture](architecture/architecture.md#blocs-and-cubits) |
| 20 | The category shares are bars, not a pie | Lengths are easier to compare than angles, and names fit beside them |
| 21 | The first entry of all takes the oldest account, usually "Cash". Later ones take the account used last | An amount and a category are then enough (A7) |
| 22 | Removing a budget ends it from this month on, and adding it again goes on with the same history | Reports of earlier months must not change |
| 23 | A running period is compared with the whole one before it, and the text says so | [Architecture](architecture/architecture.md#decisions) |
| 24 | Two colours only for charts | The green and the blue of the texts are too dark or too pale for bars. The new pair passes a check for colour blindness |
| 25 | The database takes care that a warning is given once | The memory of the app is empty after a restart |
| 26 | The app does not offer to copy a database that cannot be opened. The plan had this | It would hand out all data without the PIN. The page explains how to come back with a backup |
| 27 | An empty file beside the secure storage says that there is a lock | Otherwise an unreadable storage would look like "no PIN" and open the app |
| 28 | Import leaves duplicates and unknown accounts out until the user agrees | Adding too little is easy to repair, adding too much is not |
| 29 | No cloud button | There is no server. A button that does nothing would be a lie ([plan](architecture/security-and-backup.md#later-cloud-backup-and-sync)) |

More decisions with their price are in the [architecture](architecture/architecture.md#decisions).

## Milestone 7: GitHub

| Task | Status | Where |
|---|---|---|
| Compare every requirement with the tests | Done. Eight had no test with their number. Four of them were covered under another name, and four got a new or renamed test: a credit card payment (C4), the length of a note (B6), a changed target (H2), no way to the internet (W11) | `test/` |
| Review of the code | Done for calculations, database, backup, app lock, forms and notifications. The other pages were reviewed in their own milestone | |
| README, roadmap, new pictures | Done | [README](../README.md) |
| Guide for contributions, MIT licence | Done | [Guide](../CONTRIBUTING.md), [licence](../LICENSE) |
| Repository | Every milestone was pushed to `main`. The tag `v0.1.0` is still to be set by the owner, because the cloud environment may not push tags | |
| Fix what appears on a phone | **Open.** No result known (issue 7) | |

The review found two mistakes. Both are fixed and have a test that failed before:

- After an unexpected error while saving, a form kept "Save" switched off forever.
- If the database could not be read, export and import looked busy forever, and the app kept its copy of the chosen file.

### Checks run

| Check | Result |
|---|---|
| `flutter analyze` | No findings |
| `flutter test`, from a fresh copy of the repository | 571 tests passed. The three integration tests passed on Linux too, without a network |
| Release file for Android | Built from this version. No internet permission |
| Links, tables, private data and secrets in the repository | Nothing broken, nothing found |
| On a phone | **Not run** |

## Milestone 6: production readiness

### What the plan asked for

| Task | Status | Where |
|---|---|---|
| App lock with PIN, waits and biometrics (I1 to I4) | Done. Biometrics and the hidden content in the list of recent apps are tested with replaced plugins only | `lib/features/security/`, `lib/core/services/`, `MainActivity.kt` |
| Backup and restore, with or without a password (J1) | Done. The phone's own file dialog has not been tried | `lib/features/backup/` |
| Export and import as CSV (J2, J3) | Done | `lib/features/backup/` |
| Cloud backup and sync (J4, J5) | **Not built, on purpose.** Designed only | [Plan](architecture/security-and-backup.md#later-cloud-backup-and-sync) |
| Erase all data, About (S5, S6) | Done | `lib/features/backup/`, `lib/features/settings/` |
| Speed with 10,000 entries | Measured on Linux, not on a phone | `integration_test/speed_test.dart` |
| Accessibility of the new pages | Same checks as every other page. TalkBack itself needs a phone | `test/app_test.dart` |
| Signing for a release | Ready. The key itself is still to be created (issue 8) | `android/app/build.gradle.kts`, [guide](release.md) |

### Checks run

| Check | Result |
|---|---|
| `flutter analyze` | No findings |
| `flutter test` | 566 tests passed, also from a fresh copy of the repository |
| Backups of database versions 1, 2 and 3 | All restored, every row the same |
| Damaged, cut off, foreign, newer and manipulated backup files | All refused, the current data unchanged |
| Erasing | A stored name is in none of the files that are left |
| Every page in 8 combinations of screen size, text size up to 200% and theme | Nothing cut off, all touch areas large enough and named |
| Integration tests on Linux, without a network, with the real file | Passed |
| 10,000 entries on Linux | Start 136 ms, no other page above 100 ms, search 24 ms after its waiting time ([all times](architecture/testing-plan.md#speed)) |
| Release file for Android | No internet permission. New: biometrics. Ready for 16 KB memory pages, 66 MB, class names obfuscated |
| REA on the release file | [Results](rea-usage.md#where-spendwise-will-use-it) |
| On a phone | **No result known** (issues 7 and 12) |

Mistakes that the tests found, which are fixed and have a test now:

- The app would never have locked after an absence. On the way back, a phone reports "hidden" a second time, and the app took that for the moment of leaving.
- No backup could be created or opened. The function for the second isolate took the open database along, and that cannot travel.
- A refused backup gave the wrong reason.
- A hidden progress bar kept moving, which would have cost battery.

## Milestone 5: advanced features

### What the plan asked for

| Task | Status | Where |
|---|---|---|
| Database version 2 and the first migration | Done, also with a real file | `lib/core/database/` |
| Budgets (E1 to E7) | Done | `lib/features/budgets/` |
| Recurring transactions (F1 to F3) and the reminder time (S4) | Done. Notifications are tested with a replaced plugin only | `lib/features/recurring/`, `lib/core/services/`, `lib/app_jobs.dart` |
| Savings goals (H1 to H6) | Done | `lib/features/goals/` |
| Reports (G1 to G7, D5) | Done | `lib/features/reports/` |
| The tabs Plan and Reports | Done | `lib/features/plan/`, `lib/core/routing/` |

### Checks run

| Check | Result |
|---|---|
| `flutter analyze` | No findings |
| `flutter test` | 510 tests passed |
| Periods of reports | 500 random periods: every day is in exactly one part, and the parts add up to the whole |
| Dashboard against report | The same month with random entries gives the same figures |
| Every page in 8 combinations of screen size, text size up to 200% and theme | Nothing cut off, all touch areas large enough and named |
| Integration tests on Linux, without a network, with the real file | Passed: the main path, the theme, and a due payment that counts in the budget and the report, once, also after a restart |
| Migration of a real version 1 file with 141 entries | All rows the same, the file is sound, a copy of the old one is kept |
| REA on the migrated file | The tables, indexes and views of the design |
| Release file for Android | No internet permission. New: notifications, vibration, start after a reboot. Ready for 16 KB memory pages, 66 MB |
| On a phone | **Not run** (issues 7 and 12) |

Mistakes that the tests found, which are fixed and have a test now:

- An open page could miss changes. Drift shares a live query between everybody with the same SQL text, and two pages with different tables had the same text.
- Going back to an earlier rhythm of a recurring transaction stopped with an error, because one due date would have been created twice.

## Milestone 4: core features

### What the plan asked for

| Task | Status | Where |
|---|---|---|
| Dashboard (A1 to A8) | Done | `lib/features/dashboard/` |
| Transactions (B1 to B9) | Done. The camera and the gallery are tested with a replaced plugin only | `lib/features/transactions/`, `lib/core/services/` |
| Accounts (C1 to C7) | Done | `lib/features/accounts/` |
| Categories (D1 to D4) | Done | `lib/features/categories/` |
| First day of the month and of the week (S1, S2) | Done | `lib/features/settings/` |
| Parts that all of them share | Done | `lib/shared/forms/`, `lib/shared/loading/`, `lib/shared/widgets/` |

### Checks run

| Check | Result |
|---|---|
| `flutter analyze` | No findings |
| `flutter test` | 376 tests passed |
| Balances against a second, simple calculation | 2,000 random steps, no difference |
| Every page in 8 combinations of screen size, text size up to 200% and theme | Nothing cut off, all touch areas large enough and named |
| Integration tests on Linux, without a network, with the real file | Passed: income, expense, transfer, edit, delete, undo, restart, and the theme |
| Release file for Android | No internet permission and none for the camera or photos, ready for 16 KB memory pages, 63 MB |
| On a phone | **Not run** (issue 7) |

The tests and the review found these mistakes, which are fixed and have a test now: "Save and add another" closed the form, the first entry took the account that comes first in the alphabet, and a form whose data could not be read showed the loading sign forever.

## Milestone 3: foundation

### What the plan asked for

| Task | Status | Where |
|---|---|---|
| Flutter project, packages, strict checks | Done | `pubspec.yaml`, `analysis_options.yaml` |
| Database version 1 with the first data | Done | `lib/core/database/` |
| Light and dark theme, reusable widgets | Done | [Design system](architecture/design-system.md) |
| App icon and start screen | Done. The iOS files are created but not built | `android/app/src/main/res/`, `ios/Runner/` |
| Navigation, texts in a translation file | Done for three tabs, settings and unknown addresses | `lib/core/routing/`, `lib/l10n/app_en.arb` |
| Types for money and dates | Done | `lib/shared/models/` |
| One feature through all layers (S3) | Done | `lib/features/settings/` |
| Start of the app, page for a failed start | Done | `lib/bootstrap.dart`, `lib/app.dart` |
| First Android build | Done, debug and release | |

### Checks run

| Check | Result |
|---|---|
| `flutter analyze` | No findings. Ten rules for silent mistakes count as errors, and each one was tried with a planted mistake |
| `flutter test` | 208 tests passed |
| Integration test on Linux, with the real file and a restart | Passed |
| Import rules between the layers | Checked by a test. Four of the five rules were tried with a planted mistake. The rule between two features follows with the second feature |
| Release file for Android | Android 7.0 or newer, no internet permission, no cloud copy, font licence included, 56 MB |
| REA on the release file | Dart 3.14.2, as expected |
| On a phone | **Not run** (issue 7) |

The tests found two mistakes in the design of Milestone 2. An interrupted first start left a file that never opened again. And a full phone showed the general text instead of the right one. Both are fixed, and a test covers each.

## Milestone 2: architecture

### What the brief asked for

| Task | Status | Where |
|---|---|---|
| Finalise the requirements | Done for all 59 features. Cloud backup and sync are designed as future steps | [Requirements](architecture/requirements.md) |
| Design the database | Done, and tried out on real SQLite | [Database design](architecture/database-design.md) |
| Define the domain entities | Done | [Entities](architecture/domain-model.md#entities) |
| Define repositories and use cases | Done | [Repositories](architecture/domain-model.md#repositories), [use cases](architecture/domain-model.md#use-cases) |
| Establish the folder structure | Done, as a plan. The folders appear with their first file | [Folders](architecture/architecture.md#folders) |
| Explain each package | Done. A build for Android is still open (issue 6) | [Packages](architecture/packages.md) |
| Show the data flow | Done | [Architecture](architecture/architecture.md#data-flow-1-saving-an-expense) |
| Plan security, backup, import, export and sync | Done | [Security and backup](architecture/security-and-backup.md) |
| Plan the tests | Done | [Testing plan](architecture/testing-plan.md) |

Files created: the seven documents in `docs/architecture/`.

### Checks run

| Check | Result |
|---|---|
| Trial project for the database | 91 tests passed |
| Trial project for one complete path, from the form to the database and back | 16 tests passed. `flutter analyze` showed no errors or warnings |
| SQL in the database document | Run on SQLite 3.55.0. Same tables, indexes and views as in the trial |
| Dart code in the documents | Compiled, or copied from the tested trial |
| Package facts | 23 packages compared with pub.dev, no difference |
| Links and tables | None broken |
| Diagrams | 12 drawn in a browser, none broken |
| Private data and secrets | None found |
| `flutter analyze` and `flutter test` in this repository | Not run, because there is no app code yet |

Both trials ran on Linux and are not in the repository. The review found one serious mistake in the trial: after a failed database update, the second start would have opened a broken file. The design was corrected, and a test now covers it.

## Milestone 1: research

### What the brief asked for

| Task | Status | Where |
|---|---|---|
| Inspect the REA repository, its documentation, architecture and dependencies | Done | [REA guide](rea-usage.md#what-rea-is) |
| Set up REA and check that it works | Done on Linux. Not tested on Windows | [Test results](rea-usage.md#what-was-tested) |
| Document how REA will be used | Done | [REA guide](rea-usage.md#where-spendwise-will-use-it) |
| Use REA on the reference app | **Not done, on purpose.** Its terms forbid reverse engineering | [REA guide](rea-usage.md#rules) |
| Study the reference app | Done, from official public sources | Private |
| Test the reference app by hand | **Open** (issue 1) | Private |
| Write the 11 research documents | Done | Private |
| Describe ten fields for every screen | Done for 30 screens | Private |
| Separate verified facts from assumptions | Done. Findings carry an evidence word | Private |
| Compare features | Done for 59 features | Private |
| Propose improvements | Done, 20 proposals. Each one became a requirement | [Requirements](architecture/requirements.md) |
| Look at the existing Flutter setup | **Open** (issue 2). The Windows PC could not be reached from here | |

Files created: the 11 private research documents, `docs/rea-usage.md` and this file.

### Checks run

| Check | Result |
|---|---|
| Structure: 11 documents, 30 screens with ten fields each, tables and headings | No errors |
| Links between documents | None broken |
| Source links | Every cited help article exists |
| Quotations from the reference app | Each one found in the official text or seen in an official screenshot |
| Arithmetic in the examples | 49 sums recalculated, none wrong |
| Diagrams | 7 drawn in a browser, none broken |
| Private data and secrets | None found |

## Next

All seven milestones are done. What comes now is in the [roadmap](../README.md#roadmap). The first step is the test on a phone.
