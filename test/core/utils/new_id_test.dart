import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/core/utils/new_id.dart';

void main() {
  test('an id is a random UUID of version 4', () {
    final ids = {for (var i = 0; i < 10000; i++) newId()};
    expect(ids, hasLength(10000));
    final version4 = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    expect(ids.every(version4.hasMatch), isTrue);
  });
}
