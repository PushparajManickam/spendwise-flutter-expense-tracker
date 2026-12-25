# Contributing

Thank you for your interest. For anything larger than a small fix, please open an issue first, so that nobody works for nothing.

## Set up

Follow [Run the app](README.md#run-the-app). Then read the [architecture](docs/architecture/architecture.md): it explains the layers, and why they are there.

## Rules of the code

Tests and the analyzer check most of them.

- **Money is a whole number of paise,** in the type `Money`. Never a `double`.
- **A day is a `CalendarDate`,** and the current time comes from the injected clock. Never call `DateTime.now()` in a rule.
- **The domain knows neither Flutter nor Drift.** A feature uses another feature only through its domain, or through the few widgets and row mappers that the [import rules](docs/architecture/architecture.md#folders) allow.
- **Balances and totals are calculated, never stored.**
- **Every visible text is in `lib/l10n/app_en.arb`,** and every colour and font size in `lib/core/theme/`.
- **Nothing private goes into a log or a notification:** no amounts, no notes, no names of accounts.
- **No code that uses the internet.** The app promises to work without it.
- **A new package needs a reason** in [packages](docs/architecture/packages.md).

## A change to a table

1. Raise the version in `lib/core/database/app_database.dart` and add a step. Never change a step that was released.
2. Run `dart run drift_dev make-migrations`. It stores the new structure and creates the code for the step. The [rules for migrations](docs/architecture/database-design.md#migrations) say why.
3. Test the way from every old version, with rows in it.

## Before you send it

```bash
dart format lib test integration_test test_driver
```

```bash
flutter analyze
```

```bash
flutter test
```

All three have to pass without a finding. New behaviour comes with a test, and a fixed mistake with a test that failed before. Tests for a [requirement](docs/architecture/requirements.md) begin with its number, for example `B3: undo brings back the photos`.

Keep each commit to one topic. Its first line says what changes, for example "Keep the photo when an entry is restored".

**Never commit** keys, passwords, `key.properties` or real financial data. Screenshots use sample data only.
