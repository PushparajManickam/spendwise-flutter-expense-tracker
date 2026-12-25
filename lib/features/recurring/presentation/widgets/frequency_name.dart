import 'package:spendwise/features/recurring/domain/recurring.dart';
import 'package:spendwise/l10n/app_localizations.dart';

String frequencyName(Frequency frequency, AppLocalizations texts) =>
    switch (frequency) {
      Frequency.daily => texts.everyDay,
      Frequency.weekly => texts.everyWeek,
      Frequency.monthly => texts.everyMonth,
      Frequency.yearly => texts.everyYear,
    };

/// What a list and a reminder call it.
String recurringName(RecurringItem item, AppLocalizations texts) =>
    item.recurring.note.isNotEmpty
    ? item.recurring.note
    : item.category?.name ?? texts.transfer;
