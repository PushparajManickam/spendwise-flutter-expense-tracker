import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/helpers/format_date.dart';
import 'package:spendwise/l10n/app_localizations_en.dart';
import 'package:spendwise/shared/models/calendar_date.dart';

void main() {
  final texts = AppLocalizationsEn();
  for (final (from, until, text) in [
    ('2026-01-25', '2026-02-25', '25 Jan to 24 Feb 2026'),
    ('2026-12-25', '2027-01-25', '25 Dec 2026 to 24 Jan 2027'),
    ('2026-07-01', '2026-07-02', '1 Jul 2026'),
  ]) {
    test('W3: $from until $until is shown as "$text"', () {
      final range = (
        from: CalendarDate.parse(from),
        until: CalendarDate.parse(until),
      );
      expect(formatRange(range, texts), text);
    });
  }

  test('S2: 1 is Monday and 7 is Sunday', () {
    expect((formatWeekday(1), formatWeekday(7)), ('Monday', 'Sunday'));
  });
}
