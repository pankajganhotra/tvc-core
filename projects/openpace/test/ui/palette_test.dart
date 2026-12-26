import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/ui/hold_button.dart';
import 'package:openpace/ui/palette.dart';

double _lum(Color c) {
  double f(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  for (final p in [openPaceLight, openPaceDark]) {
    test('${p.brightness.name} text pairs meet AA', () {
      expect(contrast(p.onSurface, p.surface), greaterThanOrEqualTo(4.5));
      expect(
        contrast(p.onSurfaceVariant, p.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        contrast(p.onSurfaceVariant, p.surfaceContainerLow),
        greaterThanOrEqualTo(4.5),
      );
      expect(contrast(p.primary, p.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(p.secondary, p.surface), greaterThanOrEqualTo(4.5));
      expect(contrast(p.onPrimary, p.primary), greaterThanOrEqualTo(4.5));
      expect(contrast(p.onError, p.error), greaterThanOrEqualTo(4.5));
      final held = holdFill(p.primary, p.onPrimary);
      expect(contrast(p.onPrimary, held), greaterThanOrEqualTo(4.5));
      expect(contrast(p.primary, held), greaterThan(1.3));
    });
  }
}
