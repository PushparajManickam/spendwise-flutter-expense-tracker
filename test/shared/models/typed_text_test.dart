import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/shared/models/calendar_date.dart';
import 'package:spendwise/shared/models/money.dart';
import 'package:spendwise/shared/models/typed_text.dart';

void main() {
  for (final (text, problem) in [
    ('', AmountProblem.missing),
    ('  ', AmountProblem.missing),
    ('abc', AmountProblem.invalid),
    ('₹5', AmountProblem.invalid),
    ('-5', AmountProblem.invalid),
    ('1.234', AmountProblem.invalid),
    ('9999999999.99', null),
    ('10000000000', AmountProblem.tooLarge),
    ('99,99,99,99,999', AmountProblem.tooLarge),
  ]) {
    test('W1: "$text" gives ${problem?.name ?? 'an amount'}', () {
      expect(readAmount(text).problem, problem);
      expect(readAmount(text).money == null, problem != null);
    });
  }

  test('an amount in a form can be read again', () {
    for (final paise in [0, 1, 10, 99, 100, 125050, 999999999999]) {
      expect(Money.tryParse(Money(paise).asInput), Money(paise));
      expect(Money(-paise).asInput, Money(paise).asInput);
    }
  });

  test('a day in an address must exist', () {
    expect(CalendarDate.tryParse('2028-02-29'), CalendarDate(2028, 2, 29));
    for (final wrong in ['', 'x', '2026-02-30', '2026-2-3', '2026-13-01']) {
      expect(CalendarDate.tryParse(wrong), isNull, reason: wrong);
    }
  });
}
