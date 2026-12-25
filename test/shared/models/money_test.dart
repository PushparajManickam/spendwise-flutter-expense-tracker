import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/helpers/format_money.dart';
import 'package:spendwise/shared/models/money.dart';

void main() {
  group('W1: reads what people type:', () {
    const accepted = {
      '1250': 125000,
      '1,250': 125000,
      '1250.5': 125050,
      '1,25,000.75': 12500075,
      '0.01': 1,
      '5.': 500,
      ' 12 ': 1200,
      '9,99,99,99,999.99': 999999999999,
    };
    for (final MapEntry(key: text, value: paise) in accepted.entries) {
      test('"$text"', () => expect(Money.tryParse(text), Money(paise)));
    }
    test('the largest one is the limit', () {
      expect(Money.tryParse('9999999999.99'), Money.max);
    });
  });

  group('W1: refuses', () {
    for (final text in [
      '',
      ' ',
      '.',
      'abc',
      '12a',
      '-5',
      '−5',
      '1.234',
      '1.2.3',
      '1e3',
      '₹5',
      '1 250',
      '10000000000',
    ]) {
      test('"$text"', () => expect(Money.tryParse(text), isNull));
    }
  });

  test('W1: adding is exact where a double is not', () {
    expect(0.1 + 0.2 == 0.3, isFalse);
    expect(const Money(10) + const Money(20), const Money(30));
  });

  test('₹1,000 minus ₹250 plus ₹50 is ₹800', () {
    final balance =
        const Money(100000) - const Money(25000) + const Money(5000);
    expect(balance, const Money(80000));
    expect(formatMoney(balance), '₹800.00');
  });

  test('sorts by amount, and a debt is negative', () {
    final amounts = [const Money(5), -const Money(7), Money.zero]..sort();
    expect(amounts, [const Money(-7), Money.zero, const Money(5)]);
    expect(amounts.first.isNegative, isTrue);
    expect(Money.zero.isNegative, isFalse);
  });

  group('shows an amount with Indian digit groups:', () {
    const texts = {
      0: '₹0.00',
      5: '₹0.05',
      100: '₹1.00',
      99999: '₹999.99',
      100000: '₹1,000.00',
      12505050: '₹1,25,050.50',
      999999999999: '₹9,99,99,99,999.99',
      -25000: '−₹250.00',
      -5: '−₹0.05',
    };
    for (final MapEntry(key: paise, value: text) in texts.entries) {
      test(text, () => expect(formatMoney(Money(paise)), text));
    }
  });

  test('what the app shows can be typed in again, for any amount', () {
    final random = Random(1);
    for (var i = 0; i < 5000; i++) {
      // Few digits as often as many digits.
      final paise = random.nextInt(1 << 32) % pow(10, random.nextInt(10) + 1);
      final money = Money(paise.toInt());
      final shown = formatMoney(money).substring(1);
      expect(Money.tryParse(shown), money, reason: 'paise=$paise');
    }
  });
}
