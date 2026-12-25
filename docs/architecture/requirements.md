# Requirements

What SpendWise must do, written as rules a test can check.

- The letters A to J are the modules of the project brief. W is for rules that hold in the whole app, and S is for settings.
- Tests, comments and commits use these IDs, for example `B3`.
- "When" is the milestone that builds the rule: M4 core features, M5 advanced features, M6 production readiness.

Words such as *spending* or *refund* have one fixed meaning. The [glossary](domain-model.md#glossary) explains them.

## Scope

| Question | Answer |
|---|---|
| Platform | Android 7.0 or newer first. The code stays ready for iOS. No web version |
| Currency | Indian rupee only, at first |
| Language | English at first. Every text sits in a translation file, so more languages can follow |
| Internet | Not used. There is no account to sign in to and no server |
| Users | One set of data on one phone. A family can share that phone. Several phones need sync, which is a future step (J5) |

## Rules for the whole app

| ID | Rule |
|---|---|
| W1 Amounts | Stored as whole paise. One entry can be ₹0.01 to ₹9,99,99,99,999.99. A form accepts `1250`, `1,250` and `1250.5`. It refuses letters, a minus and more than two decimals. Nobody ever has to type a minus |
| W2 Totals | Income is all income entries. Spending is expenses minus refunds. Savings is income minus spending. Transfers count in none of them. Every screen uses this one definition |
| W3 Periods | A period includes its first day and stops before the first day of the next one. A month starts on the day chosen in S1 and is named after the calendar month it starts in. If that day is not the 1st, the screen also shows the dates: "25 Jan to 24 Feb" |
| W4 Percentages | One function rounds to a whole percent, halves up: 63.85% becomes 64%. "Reached" is decided by comparing paise, never percentages. Rounded shares may add up to 99% or 101%, so the exact amounts stand beside them |
| W5 Dates | An entry belongs to a calendar day, not to a moment. The day never changes when the phone moves to another time zone. Allowed: 1 January 2000 to today |
| W6 Forms | Saving shows every problem at once, each beside its field, with a hint on how to fix it. Tapping Save twice saves once. If saving fails, the form keeps what was typed. Leaving a changed form asks first |
| W7 Deleting | Deleting a transaction or a contribution offers Undo for at least 5 seconds. Everything that cannot be undone asks first and names what will be lost |
| W8 Screens | Every screen has a loading state, an empty state with a helpful button, and an error state with "Try again" |
| W9 Accessibility | Text can grow to 200% without hiding a control. Touch areas are at least 48 × 48 logical pixels. Contrast is at least 4.5:1 for text. Every control and chart has a label for screen readers. Colour is never the only sign |
| W10 Layout | Works from 320 logical pixels wide up to a tablet, upright and sideways. Navigation is at the bottom on narrow screens and at the side from 600 logical pixels |
| W11 Offline | Every feature works in flight mode. The release build has no internet permission. There are no ads and no trackers |
| W12 Texts | No visible text is written directly in the code |
| W13 Design | Light and dark theme from one design system of our own. Icons, colours and illustrations are original or standard ones |

## A. Dashboard

| ID | Feature | Rules | When |
|---|---|---|---|
| A1 | Total balance | The sum of all account balances. Debts lower it. It is always today's figure, whichever month is shown. "Includes 1 archived account" appears when an archived account still has a balance | M4 |
| A2 | Income and spending | For the month shown | M4 |
| A3 | Monthly savings | Income minus spending. Below zero it reads "₹2,000.00 more spent than earned" | M4 |
| A4 | Recent transactions | The five newest of the month shown, with a link to all of them | M4 |
| A5 | Category breakdown | The five largest categories of the month, and the rest as one line. A tap opens the transactions behind a line | M4 |
| A6 | Monthly spending chart | One bar for each day, and a list with the same numbers | M4 |
| A7 | Quick add | An add button on every main screen. Date, type and the account used last are filled in, so an amount and a category are enough | M4 |
| A8 | Date filter | A month switcher, from the month of the oldest entry to the current month | M4 |

All figures on the dashboard are read at one moment. They agree with each other even while something is being saved.

## B. Transactions

| ID | Feature | Rules | When |
|---|---|---|---|
| B1 | Add income and expenses | Amount, account and category are required. "Save and add another" keeps the date and the account, for a whole day of receipts | M4 |
| B2 | Edit | Every field can change, the type too. Afterwards all balances and reports are as if the entry had always been like that | M4 |
| B3 | Delete | With Undo (W7). Undo brings back the photos and the place in the list | M4 |
| B4 | Search | Finds text in notes, category names and account names. Upper and lower case do not matter for A to Z | M4 |
| B5 | Filter | By dates, account and category, together with the search. Active filters are visible, and each can be removed. An account filter finds both sides of a transfer | M4 |
| B6 | Notes | Up to 500 characters | M4 |
| B7 | Photos | Up to five for each entry, from the camera or the gallery. The app keeps its own copy, at most 1600 pixels on the longer side | M4 |
| B8 | Types | Income, expense, refund and transfer. A refund lowers the spending of its category. A transfer moves money between two different accounts and changes no totals | M4 |
| B9 | Checks | A message of its own for each problem: amount missing, wrong or too large; date in the future or too old; account or category missing; both accounts of a transfer the same | M4 |

Edge cases:

- An entry whose account or category was archived later can still be edited. New entries cannot choose archived ones.
- If the phone's clock was wrong and an entry now lies in the future, it stays visible and can be corrected.
- If a photo file is missing, the entry shows a placeholder and still works.
- If the app is closed while saving, the entry is either saved completely or not at all.

## C. Accounts

| ID | Feature | Rules | When |
|---|---|---|---|
| C1 | Types | Cash, bank, savings, credit card and loan. The last two are debts | M4 |
| C2 | Several accounts | No limit. Two active accounts cannot have the same name. Lists are sorted by name | M4 |
| C3 | Balances | Opening balance plus all entries. Always calculated, never stored | M4 |
| C4 | Transfers | See B8. Paying a credit card is a transfer, so a purchase counts as spending only once | M4 |
| C5 | History | All entries of one account, newest first, with the balance after each one | M4 |
| C6 | Archive and delete | An account with entries is archived and keeps its history. An unused one can be deleted. An archived account can be brought back | M4 |
| C7 | Correct a balance | The user types the real balance. The app adds one visible entry for the difference, in its own category "Balance correction". It counts as income or spending like any other entry | M4 |

Edge cases:

- An overdrawn bank account or an overpaid card is entered with "I owe" or "I have", not with a minus.
- From M5 on, archiving is refused while a recurring transaction or a goal still uses the account. The message names it.
- The name of an archived account can be used again. Bringing the old one back then asks for another name.

## D. Categories

| ID | Feature | Rules | When |
|---|---|---|---|
| D1 | Income and expense categories | Two separate lists, sorted by name. A category cannot move from one list to the other | M4 |
| D2 | Own categories | Add, rename and archive. Delete only while unused. From M5 on, archiving is refused while a budget or a recurring transaction still uses the category | M4 |
| D3 | Icons | Chosen from a fixed set, always shown together with the name | M4 |
| D4 | Colours | Chosen from a fixed set that is readable in light and dark theme | M4 |
| D5 | Category reports | See G3 | M5 |

The first start creates one account called "Cash" and these categories. The user can change all of them.

| Kind | Categories at the first start |
|---|---|
| Expenses | Food, Groceries, Transport, Rent, Bills, Shopping, Health, Education, Entertainment, Travel, Family, Other |
| Income | Salary, Business, Interest, Gifts, Other |

"Balance correction" (C7) belongs to the app and cannot be renamed, archived or deleted.

## E. Budgets

| ID | Feature | Rules | When |
|---|---|---|---|
| E1 | Monthly budget | One budget for all spending | M5 |
| E2 | Category budgets | At most one for each expense category | M5 |
| E3 | Limits | A change counts "only this month" or "from this month on". It can start in the current month or later. Earlier months never change | M5 |
| E4 | Share used | Spending divided by the limit. A second mark shows how much of the month has passed | M5 |
| E5 | Remaining | "₹758.00 left" or "Over by ₹242.00" | M5 |
| E6 | Warnings | At 80% and at 100%, in the app and as a notification. Each is sent once for a budget and month | M5 |
| E7 | History | The last 12 months, each with the limit that applied then | M5 |

From M5 on, the dashboard also shows budgets: the overall one first, then the ones with the highest share used, three in total.

Edge cases:

- ₹499.99 of ₹500.00 is not "reached", although it rounds to 100%.
- If one purchase passes 80% and 100% together, only the 100% warning is sent.
- If refunds are larger than expenses, the share used is 0%.
- Editing an old month changes what was spent in that month, not its limit, and sends no warning.
- Removing a budget ends it from the current month on. Earlier months keep theirs, so the history stays.

## F. Recurring transactions

| ID | Feature | Rules | When |
|---|---|---|---|
| F1 | Daily, weekly, monthly, yearly | From a first date, with an optional last date. Each due date creates exactly one entry, however often the app is opened. The 31st becomes the last day of a shorter month and goes back to the 31st after it | M5 |
| F2 | Income and expenses | Transfers too | M5 |
| F3 | Reminders | Can be turned on for each recurring transaction: a notification on the day before, at the time chosen in S4. A list shows what is due in the next 30 days | M5 |

Edge cases:

- Entries are created when the app is opened or comes back to the front. After three closed days there are three entries, each with its own due date.
- The first date may lie in the past. The form then says how many entries will be created at once.
- A change counts for future dates only. Deleting a recurring transaction keeps the entries it created.
- A created entry that the user deletes does not come back.
- If more than 100 entries are waiting, the app asks before it creates them. A wrong phone clock is the likely reason.
- Daily payments have no reminder, because it would arrive every day.
- The app asks for permission to send notifications when the first reminder is turned on or the first budget is created, not at the first start. If the user says no, warnings and due payments still appear inside the app.
- A phone may deliver a reminder some minutes late, and some makers stop apps in the background. The list inside the app is always right.

## G. Reports

| ID | Feature | Rules | When |
|---|---|---|---|
| G1 | Day, week, month, year | With the total, the change from the period before, and "so far" for the current period. A running period is compared with the whole one before it, and the text says so | M5 |
| G2 | Income against expenses | Two bars for each part of the period | M5 |
| G3 | By category | Amount and share, largest first. A category below zero because of refunds is listed but has no share and no bar | M5 |
| G4 | By account | Income and spending of each account | M5 |
| G5 | Savings trend | Savings of each of the last 12 months | M5 |
| G6 | Custom range | Any first and last day | M5 |
| G7 | Charts | Every chart has a list with the same numbers | M5 |

If the period before had no spending, the report says "No spending last month" instead of a percentage.

## H. Savings goals

| ID | Feature | Rules | When |
|---|---|---|---|
| H1 | Create | Name and target. A target date and a linked account are optional | M5 |
| H2 | Target amount | Can be changed at any time | M5 |
| H3 | Progress | The sum of all contributions divided by the target | M5 |
| H4 | Contributions | With a linked account, a contribution is a transfer into it. Without one, it is only a record and changes no balance | M5 |
| H5 | Remaining | Target minus contributions, never below zero | M5 |
| H6 | Completed | As soon as contributions reach the target. Deleting a contribution opens the goal again | M5 |

A goal that is no longer needed can be archived. Deleting a goal keeps its transfers. Contributions without an account are deleted with it, and the question before deleting says so.

## I. Security

| ID | Feature | Rules | When |
|---|---|---|---|
| I1 | App PIN | Six digits, optional. After five wrong attempts there is a wait that grows. Restarting the app does not shorten it | M6 |
| I2 | Biometrics | Optional, after a PIN is set. The PIN always works too | M6 |
| I3 | Secure settings | Changing or turning off the lock asks for the PIN | M6 |
| I4 | Sensitive information | With a PIN, the app locks at every start and after one minute in the background, and the recent-apps view hides its content. Notifications never show amounts on a locked phone. Nothing private is written to a log | M6 |

[Security and backup](security-and-backup.md) has the details of I and J.

## J. Backup and sync

| ID | Feature | Rules | When |
|---|---|---|---|
| J1 | Local backup | One file with all data and all photos, saved where the user chooses, with an optional password. Restoring checks the file first. A damaged or too new file is refused, and the current data stays untouched | M6 |
| J2 | Export | Transactions of a chosen period as a CSV file for a spreadsheet. It is not a backup, and the screen says so | M6 |
| J3 | Import | Adds transactions from a CSV file. A preview shows what will be added, which rows are wrong, and which look like duplicates | M6 |
| J4 | Cloud backup | **Future.** Designed, not built. No button is shown | Later |
| J5 | Sync between devices | **Future.** Designed, not built. No button is shown | Later |

## S. Settings

| ID | Feature | Rules | When |
|---|---|---|---|
| S1 | First day of the month | 1 to 28, because every month has those days. A change regroups all months, past ones too. No entry changes. The app says this before saving | M4 |
| S2 | First day of the week | Any weekday. Monday at first | M4 |
| S3 | Theme | Like the phone, light or dark | M3 |
| S4 | Reminder time | 9:00 at first | M5 |
| S5 | Erase all data | Asks first, and offers to save a backup | M6 |
| S6 | About | App version and the licences of all packages | M6 |

A change of S1 can give the current month another name. Example: on 24 December, the day changes from 1 to 25. The current month is now "November" (25 Nov to 24 Dec), and a budget that began in December starts again the next day. The budget page shows from when it applies.

## Speed limits

With 10,000 transactions, on a real mid-range Android phone, in a release or profile build:

| Action | Limit |
|---|---|
| Start the app until the dashboard shows its figures | 2 seconds |
| Read all figures of the dashboard | 100 milliseconds |
| Show search results after the last letter | 400 milliseconds, of which 300 are waiting for the next letter |
| Save an entry | 100 milliseconds |
| Scroll a long list | 99 of 100 frames ready within 16 milliseconds |

These are targets for a phone, and no phone has been measured yet. On a server they were met by a wide margin, for the database ([results](database-design.md#speed)) and for whole pages ([results](testing-plan.md#speed)).

## Not in the first version

| Left out | Reason |
|---|---|
| Card billing periods and instalments | The most complex rules in this field. A card works without them |
| Several currencies | Every total would need an exchange rate |
| Subcategories | Reports and budgets would need a second level |
| Taking money back out of a goal | Editing or deleting a contribution covers mistakes |
| Every two weeks, every three months | One extra column later |
| Own order for accounts and categories | Lists sorted by name are enough at first. One extra column later |
| Changing many entries at once, calendar view, tags, home-screen widgets | Useful, but the core comes first |

The database can grow into each of these with a migration that adds columns or tables.
