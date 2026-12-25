import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/core/theme/app_colors.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/core/theme/category_colors.dart';

/// How much two colours differ in brightness, from 1 (not at all) to 21
/// (black and white). The formula comes from the WCAG standard.
double _contrast(Color a, Color b) {
  final (first, second) = (a.computeLuminance(), b.computeLuminance());
  return (max(first, second) + 0.05) / (min(first, second) + 0.05);
}

void main() {
  for (final MapEntry(key: name, value: theme) in {
    'light': lightTheme,
    'dark': darkTheme,
  }.entries) {
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;
    final backgrounds = {
      'page': scheme.surface,
      'sheet': scheme.surfaceContainer,
    };

    group('W9: $name theme,', () {
      for (final MapEntry(key: place, value: background)
          in backgrounds.entries) {
        for (final MapEntry(key: use, value: color) in {
          'text': scheme.onSurface,
          'secondary text': scheme.onSurfaceVariant,
          'links': scheme.primary,
          'income': colors.income,
          'errors': scheme.error,
        }.entries) {
          test('$use can be read on a $place', () {
            expect(_contrast(color, background), greaterThanOrEqualTo(4.5));
          });
        }
        test('the frame of a field can be seen on a $place', () {
          expect(
            _contrast(scheme.outline, background),
            greaterThanOrEqualTo(3),
          );
        });
      }

      for (final MapEntry(key: use, value: (color, background)) in {
        'button text': (scheme.onPrimary, scheme.primary),
        'text on a button that deletes': (scheme.onError, scheme.error),
        'the icon of the chosen tab': (
          scheme.onSecondaryContainer,
          scheme.secondaryContainer,
        ),
        'a short message': (scheme.onInverseSurface, scheme.inverseSurface),
        'its button': (scheme.inversePrimary, scheme.inverseSurface),
      }.entries) {
        test('$use can be read', () {
          expect(_contrast(color, background), greaterThanOrEqualTo(4.5));
        });
      }
    });
  }

  for (final MapEntry(key: name, value: (light, dark))
      in categoryColors.entries) {
    test('D4: the category colour $name can be seen in both themes', () {
      for (final (color, scheme) in [
        (light, lightTheme.colorScheme),
        (dark, darkTheme.colorScheme),
      ]) {
        // Also the contrast of the icon, which has the colour of the sheet.
        expect(
          _contrast(color, scheme.surfaceContainerLowest),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  }

  test('W13: the change between the themes includes our own colours', () {
    final light = lightTheme.extension<AppColors>()!;
    final dark = darkTheme.extension<AppColors>()!;
    expect(light.lerp(dark, 0).income, light.income);
    expect(light.lerp(dark, 1).income, dark.income);
    expect(light.lerp(dark, 1).totalLine, dark.totalLine);
    expect(light.lerp(null, 0.5), light);
  });
}
