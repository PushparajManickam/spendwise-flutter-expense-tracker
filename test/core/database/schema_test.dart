import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../support/database.dart';

void main() {
  test('the tables are the ones stored for this version', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final file = File(
      'drift_schemas/app/drift_schema_v${db.schemaVersion}.json',
    );
    final snapshot =
        jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    final stored = snapshot['fixed_sql']! as List<Object?>;

    String plain(String sql) => sql
        .replaceFirst(' IF NOT EXISTS', '')
        .replaceFirst(RegExp(r';\s*$'), '');
    final expected = {
      for (final entry in stored)
        if (entry case {
          'name': final String name,
          'sql': [{'sql': final String sql}],
        })
          name: plain(sql),
    };
    final rows = await db
        .customSelect('SELECT name, sql FROM sqlite_schema WHERE sql NOT NULL')
        .get();
    final actual = {
      for (final row in rows)
        row.read<String>('name'): plain(row.read<String>('sql')),
    };

    expect(expected, hasLength(greaterThan(8)));
    expect(
      actual,
      expected,
      reason:
          'tables.drift has changed. A version that somebody uses stays as it '
          'is: raise schemaVersion and run "dart run drift_dev '
          'make-migrations".',
    );
  });
}
