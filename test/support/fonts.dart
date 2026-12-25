import 'dart:convert';

import 'package:flutter/services.dart';

/// Loads the fonts of the app. Without this, a test draws every letter as a
/// square of the same width, and a text that is too long goes unnoticed.
Future<void> loadFonts() async {
  final manifest = await rootBundle.loadStructuredData(
    'FontManifest.json',
    (json) async => jsonDecode(json) as List<Object?>,
  );
  for (final entry in manifest) {
    if (entry case {
      'family': final String family,
      'fonts': final List<Object?> fonts,
    }) {
      final loader = FontLoader(family);
      for (final font in fonts) {
        if (font case {'asset': final String asset}) {
          loader.addFont(rootBundle.load(asset));
        }
      }
      await loader.load();
    }
  }
}
