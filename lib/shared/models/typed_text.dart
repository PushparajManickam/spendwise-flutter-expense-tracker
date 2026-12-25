import 'package:spendwise/core/constants/limits.dart';
import 'package:spendwise/shared/models/money.dart';

enum AmountProblem { missing, invalid, tooLarge }

/// Reads the amount of a form. Exactly one of the two results is set.
({Money? money, AmountProblem? problem}) readAmount(String text) {
  final money = Money.tryParse(text);
  if (money != null) return (money: money, problem: null);
  final digits = text.trim().replaceAll(',', '');
  return (
    money: null,
    problem: switch (digits) {
      '' => AmountProblem.missing,
      _ when RegExp(r'^\d{11,}(\.\d{0,2})?$').hasMatch(digits) =>
        AmountProblem.tooLarge,
      _ => AmountProblem.invalid,
    },
  );
}

enum NameProblem { missing, tooLong }

/// [name] has no spaces around it.
NameProblem? checkName(String name) {
  if (name.isEmpty) return NameProblem.missing;
  // Counts like the database. One emoji can be two units in Dart.
  if (name.runes.length > Limits.nameLength) return NameProblem.tooLong;
  return null;
}
