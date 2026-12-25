import 'dart:ui';

import 'package:spendwise/core/database/app_database.dart';
import 'package:spendwise/core/utils/new_id.dart';
import 'package:spendwise/l10n/app_localizations.dart';

/// The two categories that belong to the app. Their ids never change.
const correctionIncomeId = 'balance-correction-income';
const correctionExpenseId = 'balance-correction-expense';

/// What a new user starts with: the settings, one account and some categories.
Future<void> addFirstData(AppDatabase db) async {
  // shortcut: always English, because there is no other translation yet. Take
  // the language of the phone as soon as there is a second one.
  final texts = lookupAppLocalizations(const Locale('en'));
  final now = DateTime.now().millisecondsSinceEpoch;

  await db
      .into(db.appSettings)
      .insert(AppSettingsCompanion.insert(updatedAt: now));
  await db
      .into(db.accounts)
      .insert(
        AccountsCompanion.insert(
          id: newId(),
          name: texts.firstAccountCash,
          type: 'cash',
          currencyCode: 'INR',
          openingBalanceMinor: 0,
          createdAt: now,
          updatedAt: now,
        ),
      );

  for (final (kind, name, icon, color, id) in [
    ('expense', texts.firstCategoryFood, 'food', 'orange', newId()),
    ('expense', texts.firstCategoryGroceries, 'groceries', 'green', newId()),
    ('expense', texts.firstCategoryTransport, 'transport', 'blue', newId()),
    ('expense', texts.firstCategoryRent, 'home', 'brown', newId()),
    ('expense', texts.firstCategoryBills, 'bill', 'yellow', newId()),
    ('expense', texts.firstCategoryShopping, 'shopping', 'pink', newId()),
    ('expense', texts.firstCategoryHealth, 'health', 'red', newId()),
    ('expense', texts.firstCategoryEducation, 'education', 'indigo', newId()),
    ('expense', texts.firstCategoryEntertainment, 'film', 'purple', newId()),
    ('expense', texts.firstCategoryTravel, 'travel', 'teal', newId()),
    ('expense', texts.firstCategoryFamily, 'family', 'lime', newId()),
    ('expense', texts.firstCategoryOther, 'other', 'grey', newId()),
    ('income', texts.firstCategorySalary, 'salary', 'green', newId()),
    ('income', texts.firstCategoryBusiness, 'business', 'blue', newId()),
    ('income', texts.firstCategoryInterest, 'interest', 'teal', newId()),
    ('income', texts.firstCategoryGifts, 'gift', 'pink', newId()),
    ('income', texts.firstCategoryOther, 'other', 'grey', newId()),
    ('expense', texts.balanceCorrection, 'scale', 'grey', correctionExpenseId),
    ('income', texts.balanceCorrection, 'scale', 'grey', correctionIncomeId),
  ]) {
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            kind: kind,
            name: name,
            icon: icon,
            color: color,
            createdAt: now,
            updatedAt: now,
          ),
        );
  }
}
