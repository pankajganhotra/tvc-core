import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

double _lin(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
double _lum(Color c) => 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);
double ratio(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  for (final entry in {'freshLight': TvcPalette.freshLight, 'freshDark': TvcPalette.freshDark}.entries) {
    final p = entry.value;
    group(entry.key, () {
      // text on surface: 4.5:1
      final text = <String, (Color, Color)>{
        'onSurface/surface': (p.onSurface, p.surface),
        'onSurface/card': (p.onSurface, p.surfaceContainerLow),
        'onSurface/surfaceHigh': (p.onSurface, p.surfaceContainerHigh),
        'onSurfaceVariant/surface': (p.onSurfaceVariant, p.surface),
        'onSurfaceVariant/card': (p.onSurfaceVariant, p.surfaceContainerLow),
        'onSurfaceVariant/surfaceHigh': (p.onSurfaceVariant, p.surfaceContainerHigh),
        'onPrimary/primary': (p.onPrimary, p.primary),
        'onPrimaryContainer/primaryContainer': (p.onPrimaryContainer, p.primaryContainer),
        'onSecondary/secondary': (p.onSecondary, p.secondary),
        'onSecondaryContainer/secondaryContainer': (p.onSecondaryContainer, p.secondaryContainer),
        'onError/error': (p.onError, p.error),
        'primary/surface': (p.primary, p.surface),
        'primary/card': (p.primary, p.surfaceContainerLow),
        'secondary/surface': (p.secondary, p.surface),
        'secondary/card': (p.secondary, p.surfaceContainerLow),
        'error/surface': (p.error, p.surface),
        'info/surface': (p.info, p.surface),
        'positive/surface': (p.positive, p.surface),
      };
      for (final e in text.entries) {
        test('text ${e.key} >= 4.5', () => expect(ratio(e.value.$1, e.value.$2), greaterThanOrEqualTo(4.5)));
      }
      // UI / graphics: 3:1
      final ui = <String, (Color, Color)>{
        'primary ring/surface': (p.primary, p.surface),
        'secondary ring/surface': (p.secondary, p.surface),
        'primary/primaryContainer track': (p.primary, p.primaryContainer),
        'secondary/secondaryContainer track': (p.secondary, p.secondaryContainer),
        'onSurfaceVariant icon/surface': (p.onSurfaceVariant, p.surface),
        'info/card': (p.info, p.surfaceContainerLow),
      };
      for (final e in ui.entries) {
        test('ui ${e.key} >= 3', () => expect(ratio(e.value.$1, e.value.$2), greaterThanOrEqualTo(3.0)));
      }
    });
  }
}
