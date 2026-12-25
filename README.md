# SpendWise

A personal finance app for Android, built with Flutter. It keeps all data on the phone and works without internet.

**Status: Milestone 6 of 7.** All planned features are there: transactions with transfers, refunds and photos, accounts, categories, budgets with warnings, recurring transactions with reminders, savings goals, reports, an app lock with PIN and biometrics, backup and restore, and export and import. The last milestone is the final check and polish. It has run on Linux, but no result from a phone is known yet. The [progress tracker](docs/PROJECT_PROGRESS.md) says what is done, tested and still open.

![Home, the list of transactions, the history of an account, the form for an entry, and the accounts](docs/images/core.png)

![Budgets with a line for the passed part of the month, savings goals, and a monthly report](docs/images/plan.png)

*Sample data.*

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
