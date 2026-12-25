# SpendWise

A personal finance app for Android, built with Flutter. It keeps all data on the phone and works without internet.

![Home with the balance and budgets, the list of transactions, the form for an entry and the accounts in the dark theme](docs/images/core.png)

![Budgets with a line for the passed part of the month, savings goals, a monthly report, and choosing a PIN](docs/images/plan.png)

*Sample data.*

**Status: version 0.1.0.** All planned features are built and tested on a computer. **It has not been confirmed on a real phone yet,** and it is in no store. The [progress tracker](docs/PROJECT_PROGRESS.md) says what was tested, and what is still open.

## What it does

- **Transactions:** income, expenses, refunds and transfers, with notes and photos. Search, filters, and undo after deleting.
- **Accounts:** cash, bank, savings, credit cards and loans, each with its history. Paying a credit card is not counted as spending twice.
- **Budgets:** for everything or for one category, with a warning at 80% and at 100%.
- **Recurring transactions** with a reminder on the day before, **savings goals,** and **reports** for a day, week, month, year or any dates.
- **App lock** with a PIN, and with fingerprint or face.
- **Backup** in one file, with a password if you like. Export and import as CSV.
- Light and dark theme, text up to 200%, labels for screen readers.

It has no account to sign in to, no ads, no trackers, and no permission to use the internet. Amounts are in Indian rupees.

## How it is built

| Topic | Choice |
|---|---|
| Architecture | Clean Architecture, one folder for each feature. A test checks the imports between the layers |
| State | BLoC. Pages follow the database, so every page updates by itself |
| Database | SQLite with Drift. The tables themselves refuse wrong rows. Tested migrations between all versions |
| Money | Whole paise, never a `double`. Balances are always calculated and never stored |
| Errors | Typed results instead of exceptions. Each failure has its own text |
| Tests | Unit, database, BLoC, widget and integration tests |

The [architecture](docs/architecture/architecture.md) explains each decision and its price.

## Run the app

You need Flutter 3.50.2. With [FVM](https://fvm.app), write `fvm` in front of each command. The version is in `.fvmrc`.

```bash
flutter pub get
```

Generated code is not in the repository. This creates it, and again after every change to a table:

```bash
dart run build_runner build
```

```bash
flutter run
```

## Test

```bash
flutter analyze
```

```bash
flutter test
```

With a phone or an emulator connected:

```bash
flutter test integration_test/entries_test.dart
```

```bash
flutter test integration_test/plan_test.dart
```

These two need an app without data. Clear its data before each of them.

How quickly the pages open with 10,000 entries is measured by [one more test](docs/architecture/testing-plan.md#speed).

## Release

[Build and release](docs/release.md) explains the signing key and the build for a store. Without a key, a release build works on your own phone only.

## Documents

| Document | Content |
|---|---|
| [Requirements](docs/architecture/requirements.md) | What the app does |
| [Architecture](docs/architecture/architecture.md) | Layers, data flow, decisions and their price |
| [Database design](docs/architecture/database-design.md) | Tables, rules, migrations |
| [Design system](docs/architecture/design-system.md) | Colours, font, reusable widgets |
| [Domain model](docs/architecture/domain-model.md) | Entities, repositories, use cases |
| [Packages](docs/architecture/packages.md) | Why each package is used |
| [Security and backup](docs/architecture/security-and-backup.md) | App lock, backup, export |
| [Testing plan](docs/architecture/testing-plan.md) | What is tested, and how |
| [Build and release](docs/release.md) | Version, signing key, store file |
| [Progress](docs/PROJECT_PROGRESS.md) | What is done, tested and open |

## Roadmap

1. Try everything on a real phone, and measure the speed there.
2. Keep an unsaved entry when Android closes the app while the camera is open.
3. First release in a store, signed with an own key.
4. A second language. All texts are in one file already.
5. An iOS build. The code is prepared, but it was never built.
6. Optional cloud backup, later sync between devices. **Only a [plan](docs/architecture/security-and-backup.md#later-cloud-backup-and-sync) so far.**

What was left out on purpose, and why, is in the [requirements](docs/architecture/requirements.md#not-in-the-first-version).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

[MIT](LICENSE). The font Anek Latin has its own licence, the [SIL Open Font License](assets/fonts/anek_latin/OFL.txt).
