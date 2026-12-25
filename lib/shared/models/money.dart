import 'package:equatable/equatable.dart';

/// An amount in whole paise. Never a double.
final class const Money(final int paise)
    extends Equatable
    implements Comparable<Money> {
  static const zero = Money(0);

  /// The largest amount one entry can have: ₹9,99,99,99,999.99.
  static const max = Money(999999999999);

  /// Reads "1,250.50". Returns null when the text is not an amount.
  static Money? tryParse(String text) {
    final match = RegExp(r'^(\d{1,10})(?:\.(\d{0,2}))?$')
        .firstMatch(text.trim().replaceAll(',', ''));
    if (match == null) return null;
    final rupees = int.parse(match[1]!);
    final paise = int.parse((match[2] ?? '').padRight(2, '0'));
    return Money(rupees * 100 + paise);
  }

  /// The form that [tryParse] reads, without the sign: "1250.50".
  String get asInput {
    final amount = paise.abs();
    final rest = amount % 100;
    return '${amount ~/ 100}${rest == 0 ? '' : '.${'$rest'.padLeft(2, '0')}'}';
  }

  bool get isNegative => paise < 0;

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);
  Money operator -() => Money(-paise);

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  List<Object?> get props => [paise];
}
