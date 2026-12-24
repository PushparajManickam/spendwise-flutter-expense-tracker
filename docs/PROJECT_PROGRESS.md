# Project progress

Last updated: 24 December 2026

| Milestone | Status |
|---|---|
| 1. Research | Finished. The hands-on phone test is still open |
| 2. Architecture | **Documents finished, waiting for approval** |
| 3. Project foundation | Not started |
| 4. Core features | Not started |
| 5. Advanced features | Not started |
| 6. Production readiness | Not started |
| 7. GitHub | The repository exists. README, screenshots and the final checks are still to do |

There is no app code yet. The brief asks for research and architecture first.

SpendWise is inspired by an existing money app, called "the reference app" here. The research about it is private and not part of this repository.

## Open issues

| No. | Issue | Needed before | Who |
|---|---|---|---|
| 1 | Do the 22 hands-on checks of the reference app on a phone | Helpful before the screens of Milestone 4, but nothing waits for them | Project owner |
| 2 | Is Flutter 3.50.2 installed through FVM on the PC? See the commands below | Milestone 3 | Project owner |
| 3 | Is the name "SpendWise" free? Which application ID? The ID cannot change after publishing | The first release. Milestone 3 can start with a placeholder | Project owner |
| 4 | REA is not tested on Windows | Milestone 6 | Both |
| 5 | The signature on REA's npm build record is not verified, because a server is blocked in the cloud environment used so far | Before connecting REA to an AI agent | Project owner |
| 6 | No Android build has run yet. The Android tools come from `dl.google.com`, which is blocked in the cloud environment used so far | Milestone 3 | Project owner allows the address, or builds on the PC |
| 7 | Nothing has run on a phone, so all times are from a server | Milestone 4 for the first run, Milestone 6 for the speed limits | Both |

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

More decisions with their price are in the [architecture](architecture/architecture.md#decisions).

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

## Next: Milestone 3, foundation

- The Flutter project itself, with the packages this milestone needs and strict code checks.
- Version 1 of the database, with the first categories and the account "Cash".
- Light and dark theme and the first reusable widgets, as an original design system.
- Navigation, texts in a translation file, and the shared types for money and dates.
- One small feature through all layers, to prove the structure: the theme setting (S3).
- Tests for all of it, and the first Android build.

No screens for transactions, accounts or categories yet. They are Milestone 4.
