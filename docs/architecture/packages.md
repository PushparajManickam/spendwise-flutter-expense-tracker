# Packages

Which packages SpendWise uses, why each one was chosen, and which ones from the brief are left out. Checked on 24 December 2026 with Flutter 3.50.2 and Dart 3.14.2.

Every package passed the same four questions:

1. Does it work with this Flutter version?
2. Is it maintained?
3. Is it necessary, or can Flutter or a few lines of our own do the job?
4. Does another chosen package already do it?

## What the app uses

| Package | Job | Why this one | From |
|---|---|---|---|
| `flutter_bloc` | State of each screen | Asked for in the brief. States are plain objects, so a test can compare them | M3 |
| `get_it` | Finds the class behind an interface | Asked for in the brief. Small, and needs no generated code | M3 |
| `drift` | Database | Asked for in the brief. Checks SQL while building, sends live updates, generates tests for migrations | M3 |
| `path_provider` | Finds the app's private folder | The folder differs between Android and iOS | M3 |
| `go_router` | Navigation | Asked for in the brief. Keeps the place in each tab | M3 |
| `material_ui` | Buttons, lists, themes | Flutter moved Material into this package. The old import is deprecated since Flutter 3.47, and new projects start with this one | M3 |
| `equatable` | Comparing entities and states | Without it, each class needs its own `==` and `hashCode`, and a forgotten field is a hidden bug | M3 |
| `intl`, `flutter_localizations` | Texts, dates, digit groups such as 1,25,000 | The standard way in Flutter | M3 |
| `bloc_concurrency` | Cancels the previous search while typing | One word instead of a timer and its mistakes. From the makers of `flutter_bloc` | M4 |
| `fl_chart` | Bar charts | Asked for in the brief. No native code. The shares of the categories are plain bars in a list, which are easier to compare than slices of a pie | M4 |
| `image_picker` | Camera and gallery | Asked for in the brief. Uses the phone's own picker, so the app needs no access to all photos | M4 |
| `flutter_local_notifications` | Reminders and budget warnings | Asked for in the brief. Works without a server | M5 |
| `timezone` | Only for the type of a planned time | `flutter_local_notifications` asks for it. The large list of time zones is not loaded | M5 |
| `sqlite3` | Opens a database file before Drift does | Needed for the copy before a migration, and to check a backup. It is already there, because Drift is built on it | M5 |
| `flutter_secure_storage` | Keeps the PIN check | Asked for in the brief. Uses the protected key storage of the phone | M6 |
| `local_auth` | Fingerprint and face | Asked for in the brief | M6 |
| `hashlib` | Argon2id for the PIN | A slow calculation on purpose, so guessing is expensive. The usual `crypto` package has no such function | M6 |
| `archive` | Backup file as ZIP, with a password | One file for data and photos, which a computer can open too | M6 |
| `flutter_file_dialog` | "Save as" and "Open" | Uses the phone's own dialog, so no storage permission is needed | M6 |

For development only:

| Package | Job | From |
|---|---|---|
| `build_runner`, `drift_dev` | Generate the Drift code | M3 |
| `very_good_analysis` | Stricter rules for `flutter analyze` than the standard ones | M3 |
| `bloc_test` | Short tests for BLoCs | M3 |
| `fake_async` | Tests of the search delay without waiting | M4 |
| `flutter_test`, `integration_test` | Part of Flutter | M3 |

A package is added in the milestone that first uses it. Until then it would only be another thing to update.

## Left out

| Package | Reason |
|---|---|
| `dio` (in the brief) | The app makes no network call. It comes with the first real server |
| `shared_preferences` (in the brief) | Settings are one row in the database. They are then part of every backup, and there is one place for data instead of two |
| `freezed`, `injectable` | Primary constructors and a short `injection.dart` do the job without more generated code |
| `drift_flutter` | Only opens the database, and we need our own settings and the copy before a migration |
| `sqlite3_flutter_libs`, `sqlcipher_flutter_libs` | No longer needed. `sqlite3` brings SQLite itself |
| `flutter_timezone` | A reminder is a moment on this phone. Its own clock is enough |
| `workmanager` | No work in the background ([reason](architecture.md#start-of-the-app)) |
| `permission_handler` | Each plugin asks for its own permission |
| `uuid`, `clock`, `path` | A few lines of Dart |
| `mocktail` | Tests use small fakes written by hand. If an interface changes, a fake stops compiling, and that is what we want |

## Checked facts

| Package | Version | Released | Licence | Publisher |
|---|---|---|---|---|
| `archive` | 4.8.0 | 22 Dec 2026 | MIT | taosengine.com |
| `bloc_concurrency` | 0.3.2 | 7 Dec 2026 | MIT | bloclibrary.dev |
| `bloc_test` | 10.0.2 | 7 Dec 2026 | MIT | bloclibrary.dev |
| `build_runner` | 2.17.2 | 16 Dec 2026 | BSD | tools.dart.dev |
| `drift`, `drift_dev` | 2.36.0 | 9 Dec 2026 | MIT | simonbinder.eu |
| `equatable` | 3.0.0 | 15 Sep 2026 | MIT | fluttercommunity.dev |
| `fl_chart` | 1.3.2 | 27 Nov 2026 | MIT | flchart.dev |
| `flutter_bloc` | 9.1.4 | 16 Dec 2026 | MIT | bloclibrary.dev |
| `flutter_file_dialog` | 3.3.8 | 18 Dec 2026 | BSD | kineapps.com |
| `flutter_local_notifications` | 23.2.0 | 15 Dec 2026 | BSD | dexterx.dev |
| `flutter_secure_storage` | 11.2.0 | 16 Sep 2026 | BSD | steenbakker.dev |
| `get_it` | 9.3.0 | 19 Sep 2026 | MIT | flutter-it.dev |
| `go_router` | 18.2.1 | 14 Dec 2026 | BSD | flutter.dev |
| `hashlib` | 4.2.5 | 24 Dec 2026 | BSD | bitanon.dev |
| `image_picker` | 1.2.4 | 6 Oct 2026 | Apache, BSD | flutter.dev |
| `intl` | 0.20.3 | 25 Jun 2026 | BSD | dart.dev |
| `local_auth` | 3.0.4 | 15 Dec 2026 | BSD | flutter.dev |
| `material_ui` | 1.14.0 | 14 Dec 2026 | BSD | flutter.dev |
| `path_provider` | 2.1.7 | 17 Dec 2026 | BSD | flutter.dev |
| `sqlite3` | 3.9.4 | 23 Dec 2026 | MIT | simonbinder.eu |
| `timezone` | 0.11.2 | 12 Oct 2026 | BSD | tools.dart.dev |
| `very_good_analysis` | 11.1.0 | 1 Dec 2026 | MIT | verygood.ventures |

Results of the check:

- All of them were installed together without a conflict.
- All licences allow use in a published app with an MIT licence. One package behind the others, `dbus`, has the MPL licence. It is used on Linux only and is not part of an Android app.
- No plugin asks for the internet permission. `timezone` brings a network package along, but SpendWise never calls it, and without the permission it could not connect.
- `flutter_file_dialog` and `hashlib` have few users compared with the others. Each sits behind a small interface or in one file, so it can be replaced in one place.

**Android build:** done in M3 with Flutter 3.50.2. The release file has no internet permission and is 66 MB (state of M6, obfuscated), because it contains the code for three kinds of processors. A store sends each phone only one of them.

## Settings the packages need on Android

| Setting | Because of | When |
|---|---|---|
| Android 7.0 or newer | Flutter 3.50 | M3 |
| No internet permission in the release build. Debug builds have it, because Flutter's tools need it | Our own rule (W11) | M3 |
| No automatic cloud copy by Android | Our own rule (I4) | M3 |
| `compileSdk` 37 and "core library desugaring" | `flutter_local_notifications` | M5 |
| Permission for notifications, and for planning them again after a restart of the phone | `flutter_local_notifications` | M5 |
| `FlutterFragmentActivity` instead of `FlutterActivity`, and a matching start theme | `local_auth` | M6 |
| Permission for biometrics. Android gives it without a question | `local_auth` | M6 |

## Handling versions

- `pubspec.yaml` allows compatible newer versions, for example `^2.36.0`. `pubspec.lock` holds the exact ones and is committed, so every computer builds the same app.
- An update is a commit of its own, after all tests have passed.
- `flutter_local_notifications` 23.2.0, `timezone` 0.11.2 and `sqlite3` came in M5. The Android release was built with them and `compileSdk` 37. It asks for notifications, vibration and the start after a reboot, and still not for the internet.
- The five packages of M6 were compared with pub.dev again before they were added. The versions in the table were still the newest.
- The first build on a computer needs the internet, because `sqlite3` downloads SQLite. The app itself does not.
