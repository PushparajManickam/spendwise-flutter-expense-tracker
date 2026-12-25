# Build and release

How to build SpendWise for a phone or a store. Every command runs in the project folder. With FVM, write `fvm` in front of `flutter` and `dart`.

## Before a release

1. Raise `version` in `pubspec.yaml`, for example from `0.1.0+1` to `0.2.0+2`. The number after `+` must grow with every upload to a store.
2. Write the same version, without the part after `+`, into `lib/core/constants/app_version.dart`. A test fails if the two differ.
3. Run `flutter analyze` and `flutter test`.
4. Do the [checks by hand](architecture/testing-plan.md#what-these-tests-cannot-show) on a real phone.

## The key

Android accepts an update only if it is signed with the same key as the installed app. Without a key of your own, the build uses the debug key. That is enough to try the app on your own phone, but no store accepts it.

**Create it once,** and outside of the project folder. `keytool` comes with Android Studio, in the folder `jbr\bin`. It asks for a password and some names.

```powershell
keytool -genkeypair -v -keystore C:\keys\spendwise.jks -alias spendwise -keyalg RSA -keysize 4096 -validity 10000
```

Then write the file `android/key.properties`, with forward slashes in the path:

```text
storeFile=C:/keys/spendwise.jks
storePassword=your password
keyAlias=spendwise
keyPassword=your password
```

- Git ignores `key.properties`, `*.jks` and `*.keystore`. **Never commit or send them.**
- Keep a copy of the key and the password in a safe place. If both are lost, nobody who has the app can get an update from you, unless the store keeps its own key.

## Build

For a store:

```bash
flutter build appbundle --obfuscate --split-debug-info=build/symbols
```

For a phone directly:

```bash
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

`--obfuscate` replaces the names of classes in the app. The folder `build/symbols` translates them back, so keep it with each release. Without it, an error report from that release cannot be read.

An app signed with another key does not replace the one on the phone. It has to be uninstalled first, and **that deletes its data**. Save a backup in the app before.

## Check the file

[REA](rea-usage.md) can read the finished file:

| Question | Expected |
|---|---|
| Which permissions? | Biometrics, notifications, vibration, start after a reboot. **Not** the internet |
| Which key? | Yours, not "Android Debug" |
| Which Dart version? | 3.14.2, which belongs to Flutter 3.50.2 |

## iOS

The project has the files for iOS, but nobody has built it yet. That needs a Mac with Xcode and an Apple developer account.
