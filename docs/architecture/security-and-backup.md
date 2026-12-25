# Security and backup

How SpendWise keeps private data private, and how the data survives a lost phone. All of it is built since M6, except the last section. Requirements I and J are the short version. No phone has tried the parts that need its hardware yet ([open](testing-plan.md#what-these-tests-cannot-show)).

## What is protected

| Situation | Protection | What it cannot do |
|---|---|---|
| Someone borrows the unlocked phone | App lock | It is optional. Without a PIN, whoever holds the phone can read everything |
| Someone looks at the recent-apps view | Content is hidden while the app lock is on | |
| Someone reads the locked screen | Notifications show names, such as "Rent", but no amounts | |
| Another app wants the data | Android keeps the files of each app apart | A rooted phone removes this wall |
| The phone is lost | The phone's own screen lock and encryption, then the app lock | A phone without a screen lock is weakly protected |
| Android copies app data to the cloud | Switched off for SpendWise | The user has to save backups. The app shows when the last one was made |
| Someone finds a backup file | Optional password | Without a password everybody can read it. The app says so before saving |
| Logs are read | They contain no names, notes or amounts | |

## App lock

- The PIN has six digits. It is optional.
- The app locks at every start, and when it was in the background for one minute or longer.
- The lock lies *over* the app and is not a page of its own. A half-filled form is still there after unlocking.
- Changing the PIN, turning the lock off, or turning biometrics on or off asks for the PIN first.

**What is stored.** Never the PIN itself, because people use the same PIN in other places. The app stores the result of a slow calculation (Argon2id with a random salt), the number of wrong attempts and the time of the last one. All of it is one value in the phone's secure storage, not in the database, so it is never part of a backup.

Beside it, an empty file in the app's folder says "there is a lock". If the phone cannot read its secure storage, this file is the difference between "locked" and "there never was a PIN".

**Why the slow calculation is not enough.** Six digits make only one million combinations. In the test, one attempt took about 50 milliseconds on a server, so a computer that has the stored value could try all of them within a day. Two things prevent that: the value sits in secure storage, which other apps cannot read, and attempts inside the app have to wait.

| Wrong attempts in a row | Wait |
|---|---|
| 1 to 4 | None |
| 5 | 30 seconds |
| 6 | 1 minute |
| 7 | 5 minutes |
| 8 | 15 minutes |
| 9 and more | 1 hour each time |

With one attempt an hour, trying all combinations would take more than 100 years.

Edge cases:

| Case | What happens |
|---|---|
| The app is closed during a wait | The wait goes on. A new attempt is counted *before* it is checked, so closing the app at the right moment gives no free attempt |
| The phone's clock is moved back | The wait starts again |
| The phone's clock is moved forward | The wait ends early. That gives one more attempt each time, which is no danger with a million combinations |
| The PIN is forgotten | With biometrics turned on: confirm, then choose a new PIN. Otherwise: erase all data and restore a backup. There is no back door |
| Someone adds a fingerprint to the phone | They can open the app if biometrics is on. Whoever knows the phone's own code can do this. The settings page says so |
| The phone cannot read its secure storage any more | The app stays locked. The phone's own screen lock opens it, and a new PIN is chosen. If the phone has no screen lock, it is treated like a forgotten PIN |
| Uninstall and install again on iOS | iOS keeps secure storage. The file "there is a lock" is gone after installing again, so the old PIN counts for nothing |
| The database cannot be opened | The error page shows no data and offers no copy of the file, because that would be a way around the lock |

## Is the database encrypted?

**Not in the first version.** The app's folder is closed to other apps, and phones that came out with Android 10 or newer always encrypt their storage. An extra key would mainly help on a rooted phone. It has a serious risk: if the phone loses the key, all data is lost.

The decision can change later without a new design. In a test, an existing database with 10,000 rows was encrypted in 27 milliseconds. After that, its texts could not be found in the file, and it opened only with the right key. This needs a different build option of the `sqlite3` package and no new package.

## Backup

One ZIP file that holds everything:

```text
SpendWise-backup-2026-12-24.zip
  manifest.json     Format number, database version, app version, time, size of every part
  data.sqlite       A complete copy of the database
  photos/           Every photo that an entry uses
```

**Creating one**

1. `VACUUM INTO` writes a complete copy of the database. Copying the open file directly is not safe. In the test, that copy had no tables, because the newest data was still in a second file.
2. The app packs the copy, the photos and the manifest, with a password if the user chose one.
3. It opens the finished file again, reads every part of it and compares it with the manifest. Only then is it a backup.
4. The phone's "Save as" dialog lets the user choose the place.

**Password.** At least ten characters. The ZIP format makes guessing cheap, so a short password would only look safe. A computer can open the file with a program such as 7-Zip. The names of the files inside stay visible, their content does not. If the password is lost, the backup is lost, and the app says this before it is set.

**Restoring one**

```mermaid
flowchart TB
  pick["Choose a file"] --> check{"SpendWise backup?<br/>Not damaged?<br/>Not from a newer app?"}
  check -->|"no"| stop["Say why.<br/>Nothing has changed"]
  check -->|"yes"| update["Update the copy to the current<br/>database version, if it is older"]
  update --> compare["Show both: entries and dates<br/>in the backup and on this phone"]
  compare -->|"cancel"| stop
  compare -->|"replace"| photos["Copy the photos"]
  photos --> rows["Replace all rows in one<br/>database transaction"]
  rows -->|"any error"| stop
  rows --> done["Plan the reminders again"]
```

- The question before replacing shows both sets of data and reminds the user to save the current one first.
- Photos have random names. A name that already exists is the same photo and is skipped, so copying them first changes nothing. If the restore stops, the next start removes the new ones as unused.
- Only rows are copied, into tables that SpendWise created itself. A file that somebody has changed cannot bring its own structure, and every row has to pass the normal checks.
- The PIN of this phone stays as it is.

| Problem | What the user sees | Current data |
|---|---|---|
| Not a SpendWise backup | "This file is not a SpendWise backup" | Unchanged |
| Wrong password | "Wrong password. Try again" | Unchanged |
| Damaged file | "This file is damaged and cannot be restored" | Unchanged |
| From a newer app | "Update SpendWise first, then restore this backup" | Unchanged |
| Phone is full | "Your phone has no space left. Nothing was changed" | Unchanged |
| App is closed in the middle | The app opens as before | Unchanged |
| A photo is missing in the backup | The entry shows a placeholder | Replaced |

The tests of the app cover every row of this table except the full phone and the forced stop. Those two, and the times, come from the trial for this design on a server:

| Test | Result |
|---|---|
| Replace all rows | Every table equals the backup. With 10,000 entries it took about 30 ms |
| One wrong row in the backup | Nothing was changed |
| App stopped by force in the middle of replacing | Nothing was changed |
| A file with a planted trigger | The trigger did not arrive |
| A file from a newer version | Refused |
| ZIP of 120 MB | Written in 0.4 seconds, with a password in 2.2 seconds |
| One byte changed, file cut off, wrong password | Each was detected. For a file without a password, this needs an option of the ZIP package, and every part has to be read. Without that, a changed photo was read as if nothing had happened |

## Export and import

The export is a CSV file for a spreadsheet, with one line for each transaction:

```text
date,type,amount,currency,account,to_account,category,note
2026-12-24,expense,250.00,INR,Cash,,Food,Lunch with Asha
2026-12-24,transfer,5000.00,INR,Bank,Savings,,
```

| Detail | Rule |
|---|---|
| Dates and amounts | Always `2026-12-24` and `1250.50`, in every language, so a program can read them |
| Special characters | UTF-8 with a mark at the start. Without it, Excel shows ₹ and Indian scripts wrongly |
| Commas, quotes and line breaks in a note | The field is put in quotes, as the CSV standard RFC 4180 describes |
| A text that starts with `=`, `+`, `-`, `@`, `'`, a tab or a line break | Gets a `'` in front. Otherwise a spreadsheet could run it as a formula. Import removes it again |

An export has no photos, budgets, goals or opening balances. The page says: "For a spreadsheet. To move to a new phone, use a backup."

**Import** reads the same format and *adds* transactions. It replaces nothing.

1. The app reads the file and shows a preview: rows that are fine, rows with a problem and its reason, and possible duplicates. A duplicate has the same date, type, amount, accounts and note as an existing entry.
2. Accounts and categories that do not exist yet are listed. They are created only if the user agrees.
3. The chosen rows are saved in one database transaction: all of them, or none.

## Later: cloud backup and sync

Neither exists, and the app shows no button for them. This is what the design already allows, and what is missing.

| | Cloud backup | Sync between devices |
|---|---|---|
| Idea | Upload the same backup file to the user's own storage | Every change goes to a server and from there to the other phone |
| Ready today | The file format, the password, the restore | Ids that are unique on all phones, and the time of the last change on every main record |
| Missing | Sign-in, network code, the internet permission, a rule for old files | All of that, and a server, a list of changes not sent yet, a mark for deleted records, and a rule for conflicts |
| Hardest question | Who can read the file? It should be encrypted before it leaves the phone | What if both phones change the same entry? Suggested: the later change wins, and the app shows what was replaced |

Sync has one more trap: two phones would both create the entry for the same due date. Their ids would have to be built from the recurring transaction and the date, so that both phones create the *same* entry.
