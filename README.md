# SpendWise

A personal finance app for Android, built with Flutter. It keeps all data on the phone and works without internet.

**Status: Milestone 3 of 7.** The foundation is finished: database, design, navigation, and the theme setting as the first complete feature. Pages for transactions and accounts come next. The [progress tracker](docs/PROJECT_PROGRESS.md) says what is done, tested and still open.

![The Home and Settings pages in the light and the dark theme](docs/images/foundation.png)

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
flutter test integration_test
```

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
