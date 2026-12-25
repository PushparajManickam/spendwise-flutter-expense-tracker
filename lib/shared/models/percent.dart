import 'dart:math';

/// The share in whole percent, halves rounded up. Null when there is nothing
/// to compare with. Below zero counts as zero.
int? percentOf(int part, int whole) =>
    whole <= 0 ? null : (max(part, 0) * 200 + whole) ~/ (whole * 2);
