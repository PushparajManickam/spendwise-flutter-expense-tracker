import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Checks the rules of `docs/architecture/architecture.md` on the real files.
void main() {
  final files = {
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File &&
          file.path.endsWith('.dart') &&
          !file.path.endsWith('.g.dart') &&
          !file.path.contains('app_localizations'))
        file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
  };
  final importLine = RegExp("^(?:import|export) '([^']+)'", multiLine: true);
  final imports = [
    for (final MapEntry(key: file, value: text) in files.entries)
      for (final match in importLine.allMatches(text)) (file, match[1]!),
  ];

  /// The imports that break a rule. An empty list is what we want.
  List<String> breaking(bool Function(String file, String target) rule) => [
    for (final (file, target) in imports)
      if (rule(file, target)) '$file imports $target',
  ];

  bool isDrift(String target) =>
      target.startsWith('package:drift/') ||
      target.startsWith('package:spendwise/core/database/');

  test('the files are found', () {
    expect(files, contains('lib/main.dart'));
    expect(imports.length, greaterThan(50));
  });

  test('only package imports, so that the other rules see every import', () {
    expect(
      breaking((_, target) => !target.startsWith(RegExp('package:|dart:'))),
      isEmpty,
    );
  });

  test('1. domain and shared models know neither Flutter nor Drift', () {
    expect(
      breaking(
        (file, target) =>
            (file.contains('/domain/') || file.contains('shared/models/')) &&
            (target.startsWith('package:flutter') ||
                target.startsWith('package:material_ui/') ||
                target == 'dart:ui' ||
                isDrift(target)),
      ),
      isEmpty,
    );
  });

  test('2. only core/database, data and the start know Drift', () {
    expect(
      breaking(
        (file, target) =>
            isDrift(target) &&
            !file.startsWith('lib/core/database/') &&
            !file.contains('/data/') &&
            file != 'lib/bootstrap.dart' &&
            file != 'lib/injection.dart',
      ),
      isEmpty,
    );
  });

  test('3. a feature uses only the domain, the widgets and the row '
      'mapper of another', () {
    final feature = RegExp('features/([^/]+)/');
    expect(
      breaking((file, target) {
        final from = feature.firstMatch(file)?[1];
        final to = feature.firstMatch(target)?[1];
        return from != null &&
            to != null &&
            from != to &&
            !target.contains('/$to/domain/') &&
            !target.contains('/$to/presentation/widgets/') &&
            // One class writes the rows of a table, whoever needs it.
            !(file.contains('/data/') && target.endsWith('_mapper.dart'));
      }),
      isEmpty,
    );
  });

  test('4. core and shared know no feature, except the route table', () {
    expect(
      breaking(
        (file, target) =>
            file.startsWith(RegExp('lib/(core|shared)/')) &&
            file != 'lib/core/routing/app_router.dart' &&
            target.contains('/features/'),
      ),
      isEmpty,
    );
  });

  test('5. each plugin is imported in exactly one file', () {
    for (final plugin in [
      'path_provider',
      'image_picker',
      'fl_chart',
      'get_it',
      'flutter_local_notifications',
      'timezone',
      'archive',
      'flutter_file_dialog',
      'flutter_secure_storage',
      'hashlib',
      'local_auth',
    ]) {
      final users = {
        for (final (file, target) in imports)
          if (target.startsWith('package:$plugin/')) file,
      };
      // The start fills get_it, and injection.dart says with what.
      expect(users, hasLength(plugin == 'get_it' ? 2 : 1), reason: plugin);
    }
  });

  test('W11: the app has no way to the internet', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, isNot(contains('android.permission.INTERNET')));
    final network = RegExp(
      r'\b(HttpClient|WebSocket|Socket|NetworkImage)\b|Image\.network|package:(http|dio)/',
    );
    expect([
      for (final MapEntry(key: file, value: text) in files.entries)
        if (network.hasMatch(text)) file,
    ], isEmpty);
  });

  test('colours and font sizes stand only in the theme', () {
    final raw = RegExp(r'Color\(0x|\bColors\.|fontSize:|fromSeed');
    expect([
      for (final MapEntry(key: file, value: text) in files.entries)
        if (!file.startsWith('lib/core/theme/') && raw.hasMatch(text)) file,
    ], isEmpty);
  });
}
