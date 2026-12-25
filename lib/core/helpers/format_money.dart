import 'package:intl/intl.dart';
import 'package:spendwise/shared/models/money.dart';

final _rupees = NumberFormat('#,##,##0', 'en_IN');

/// ₹1,25,050.50. Both parts are whole numbers, so nothing is rounded.
String formatMoney(Money money) {
  final amount = money.paise.abs();
  final rupees = _rupees.format(amount ~/ 100);
  final paise = (amount % 100).toString().padLeft(2, '0');
  return '${money.isNegative ? '−' : ''}₹$rupees.$paise';
}
