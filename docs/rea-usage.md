# How REA is used

REA (Reverse Engineer Anything) looks inside finished software and reports what it finds, with evidence. This document says what was set up, what was tested, and where SpendWise will use it.

**In short:** REA works. It was not run on the app that inspired SpendWise, because the terms of that app forbid reverse engineering. SpendWise uses REA on its own builds, to check what is really inside the app that users install.

## What REA is

| Item | Finding |
|---|---|
| Project | [github.com/morluto/rea](https://github.com/morluto/rea), MIT licence, written in TypeScript |
| Package | `rea-agents` on npm. Version tested: 7.2.0 |
| How it runs | On your own computer, either as single terminal commands or as a server (MCP) that an AI coding agent calls |
| What it returns | "Evidence": the result, the SHA-256 of the file it read, how sure it is, how much it covered, and its limits |

### How it is built

```mermaid
flowchart LR
  Cli[Terminal command] --> Flow[Application workflow]
  Agent[AI agent through MCP] --> Flow
  Flow --> Jadx[JADX: Android packages]
  Flow --> Readers[Built-in readers: signatures, Flutter builds]
  Flow --> Sqlite[SQLite inspector]
  Jadx --> Evidence[Evidence record]
  Readers --> Evidence
  Sqlite --> Evidence
```

The core (domain and contracts) knows nothing about the outside tools. Each tool sits behind its own provider, and the terminal and MCP parts share the same workflows. Dependencies point inwards. SpendWise's Clean Architecture follows the same idea: a budget rule should not know that Drift exists.

| Main dependency | Job |
|---|---|
| `@modelcontextprotocol/server` and `client` | Talk to AI agents |
| `zod` and `ajv` | Check inputs and outputs |
| `playwright-core` | Inspect websites in a browser |
| `pino` | Logging |
| JADX helper (separate download, needs Java) | Read Android packages |
| `frida` (optional) | Attach to running programs. SpendWise does not need it |

### What it cannot do

- **It does not recover the original source code.** A decompiler writes new code that behaves in a similar way. For Flutter apps REA reports versions, package names and class names, not Dart source.
- **It does not show how the app behaves when it runs.** It only reads the file.
- **An empty search proves nothing when coverage says "partial".** The compiled test app below contains 14 web addresses that REA's search does not list, because it lists only package and class names. Looking for leaked keys needs another tool.
- **It does not give permission.** REA's [disclaimer](https://github.com/morluto/rea/blob/main/DISCLAIMER.md) says that possession of a file "does not by itself establish permission for every operation".

## What was tested

Tested on 24 December 2026 on Linux with Node.js 24.24.0, Java 21 and the JADX helper 0.8.0. REA ran as single commands in a temporary folder. It was not connected to any AI agent.

Three safe targets were used: the ApiDemos 6.0.18 test app from Appium (Apache-2.0), LocalSend 1.17.0, which is an open-source Flutter app (Apache-2.0), and a small database made for this test.

| Check | Result | Passed? |
|---|---|---|
| `rea --version` | 7.2.0 | Yes |
| Downloaded files | SHA-256 of Node.js and the JADX helper match the published values. The npm package matches its published SHA-512 | Yes |
| Origin of the npm package | The build record names the right release. Its signature could not be checked, because the server that holds the keys is blocked here | Partly |
| `rea doctor --provider jadx` | Healthy | Yes |
| `rea doctor` | Reports missing parts (Hopper, Ghidra, IDA, Kuna, agent registration). SpendWise needs none of them | Expected |
| `inspect-android-package` on ApiDemos | Right name and version, 14 permissions, 355 components, 2,876 classes | Yes |
| `inspect-apk-signature` on ApiDemos | Signature scheme v2, one signer | Yes |
| `identify-flutter-build` on ApiDemos | "Not Flutter", which is right | Yes |
| `identify-flutter-build` on LocalSend | Dart 3.5.4. LocalSend's source pins Flutter 3.24.5, which ships Dart 3.5.4 | Yes |
| `inspect-dart-aot` on LocalSend | Finds the package `archive`, which is in LocalSend's lock file | Yes |
| `inspect-sqlite-database` on our database | Full structure, and the stored amount 12550 | Yes |
| Phone commands (ADB) | No phone or ADB here | Not tested |
| REA on Windows | The Windows PC could not be reached from here | Not tested |

## Where SpendWise will use it

| When | Command | Question it answers |
|---|---|---|
| M3, first build | `identify-flutter-build` | Which Dart version is really in the app? |
| M5, after a migration | `inspect-sqlite-database` | Does the database on disk match the documented design? |
| M6, release build | `inspect-android-package` | Which permissions does it ask for? Is INTERNET missing, as planned? Which parts can other apps open? |
| M6, release build | `inspect-apk-signature` | Is it signed with the release key and not the debug key? |
| M6, release build | `inspect-dart-aot` | Are class names still readable after obfuscation? |

The first check is done. On 25 December 2026, REA 7.2.0 found Dart 3.14.2 (stable) in the release file of Milestone 3, for all three kinds of processors. That is the version that belongs to Flutter 3.50.2. SHA-256 of the file: `2c69089eecbce83522028231b6d868a21c7c7819720205bf4ba30a6f76515c36`. The file is not published, and a new build can have another number.

The second check is done too, on the same day and with the same version. `inspect-sqlite-database` read a file with sample data that the app had migrated from version 1 to 2. It found all 19 tables, indexes and views of the [database design](architecture/database-design.md), and every column is in the document. SHA-256: `4961d4905b0f7338dcf8667290a2f427b11d8c5d0bba7731fc6ad3257d60f6c9`. The release file of Milestone 5 contains Dart 3.14.2 as well.

The three checks for Milestone 6 were made on 25 December 2026 with REA 7.2.0, on the obfuscated release file with the SHA-256 `5749fb57b9bacf729e7ea66ab021411450e80866652ab802c49f99c7c74e375a`:

| Question | Answer |
|---|---|
| Permissions | Biometrics (new and old name), notifications, vibration, start after a reboot, and one that Android's own library adds for the app itself. No internet. Read with Android's `aapt2` instead of `inspect-android-package`, because the JADX helper was not installed |
| Signature | Scheme v2, signed by "Android Debug". That is right for now, because the key for the store does not exist yet. With a throwaway key, the build chose that key |
| Class names | `inspect-dart-aot` finds none of the app's class names. A plain search in the file agrees, and in the file of Milestone 5, which is not obfuscated, the same search finds them |

These checks add to the automated tests. They do not replace them.

## Setting it up on the Windows PC

These steps follow REA's [installation guide](https://github.com/morluto/rea/blob/main/docs/getting-started/installation.md) and [Android guide](https://github.com/morluto/rea/blob/main/docs/guides/android/android-analysis.md).

1. Check Node.js. REA needs 24.22.1 or later in the 24 line, or 26.12.1 or later. Version 22.23.4 or later in the 22 line also runs REA, but not the SQLite command.

   ```powershell
   node --version
   ```

2. Open PowerShell in a folder outside the project and run one command. npm downloads the tested version.

   ```powershell
   npx -y rea-agents@7.2.0 --version
   ```

3. Inspect a build. This works without Java:

   ```powershell
   npx -y rea-agents@7.2.0 identify-flutter-build "D:\path\to\app-release.apk" --json
   ```

4. Only `inspect-android-package` needs more: a full JDK, version 17 or later, and the JADX helper. The one inside Android Studio should work, but this was not tested. This block downloads the helper, checks it and tells REA where it is:

   ```powershell
   $jar = Join-Path $HOME '.local\share\rea\android\jadx-headless-mcp-0.8.0-all.jar'
   New-Item -ItemType Directory -Force (Split-Path $jar) | Out-Null
   Invoke-WebRequest -Uri 'https://github.com/1013503897/jadx-headless-mcp/releases/download/v0.8.0/jadx-headless-mcp-0.8.0-all.jar' -OutFile $jar
   if ((Get-FileHash -Algorithm SHA256 $jar).Hash.ToLowerInvariant() -ne '4b9a01c23845c123c217840182d2b5f2c26a7ca20dec3d08810b310fc80a2372') { throw 'The file does not match the expected SHA-256' }
   $env:REA_JADX_MCP_JAR = $jar
   ```

Connecting REA to an AI agent is optional, and SpendWise does not need it. `npx rea-agents setup` does it: it shows a plan, asks for approval and backs up the existing configuration.

## Rules

1. Run REA only on SpendWise's own builds, or on software whose licence allows it.
2. Do not run it on another company's app without written permission.
3. Use made-up data. Results can contain file paths and database rows, so they are never committed.
4. REA can keep large results in a cache in your home folder. Add `--no-retain` when the data is private.
5. With every result, write down the REA version, the command, the file's SHA-256 and the limits it states.
