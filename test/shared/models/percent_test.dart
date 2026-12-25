import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/shared/models/percent.dart';

void main() {
  for (final (part, whole, percent) in [
    (6385, 10000, 64),
    (125, 1000, 13),
    (124, 1000, 12),
    (49999, 50000, 100),
    (-5, 100, 0),
    (1, 0, null),
    (300, 100, 300),
  ]) {
    test('W4: $part of $whole is $percent%', () {
      expect(percentOf(part, whole), percent);
    });
  }
}
