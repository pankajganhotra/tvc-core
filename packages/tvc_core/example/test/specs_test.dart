import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/testing.dart';
import 'package:tvc_core_gallery/main.dart';
import 'package:tvc_core_gallery/palettes.dart';
import 'package:tvc_core_gallery/specs/specs.dart';

double _lum(Color c) {
  double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

/// Every visible paragraph keeps each word on one line (no "₹38,50 / 0", no "Add expens / e"),
/// and no two fixed paragraphs come closer than 4 dp (no "FriendsActiv…"). Returns the problems found.
List<String> textLayoutProblems(WidgetTester t) {
  final problems = <String>[];
  final screen = Offset.zero & t.view.physicalSize / t.view.devicePixelRatio;
  final paras = <(String, Rect)>[];
  for (final e in find.byType(RichText).evaluate()) {
    final r = e.renderObject! as RenderParagraph;
    if (!r.attached || !r.hasSize || r.size.isEmpty) continue;
    final rect = MatrixUtils.transformRect(r.getTransformTo(null), Offset.zero & r.size);
    if (!rect.overlaps(screen)) continue;
    final text = r.text.toPlainText();
    for (final m in RegExp(r'\S+').allMatches(text)) {
      final boxes = r.getBoxesForSelection(TextSelection(baseOffset: m.start, extentOffset: m.end));
      if (boxes.map((b) => b.top.round()).toSet().length > 1) problems.add('word "${m[0]}" wraps in "$text"');
    }
    // Overlap only matters for fixed text (bars, pinned buttons, nav labels): list content may
    // scroll under a bar or FAB by design.
    final inScroll = find
        .ancestor(of: find.byWidget(e.widget), matching: find.byType(Scrollable))
        .evaluate()
        .isNotEmpty;
    if (text.trim().isNotEmpty && !inScroll) paras.add((text, rect.inflate(2)));
  }
  for (var i = 0; i < paras.length; i++) {
    for (var j = i + 1; j < paras.length; j++) {
      if (paras[i].$2.overlaps(paras[j].$2)) problems.add('"${paras[i].$1}" overlaps "${paras[j].$1}"');
    }
  }
  return problems;
}

void main() {
  group('palettes meet WCAG AA', () {
    for (final app in AppPalettes.all) {
      for (final p in [app.light, app.dark]) {
        test('${app.name} ${p.brightness.name}', () {
          final pairs = {
            'onSurface/surface': (p.onSurface, p.surface),
            'onSurfaceVariant/surface': (p.onSurfaceVariant, p.surface),
            'onSurfaceVariant/card': (p.onSurfaceVariant, p.surfaceContainerLow),
            'onPrimary/primary': (p.onPrimary, p.primary),
            'onPrimaryContainer/primaryContainer': (p.onPrimaryContainer, p.primaryContainer),
            'onSecondaryContainer/secondaryContainer': (p.onSecondaryContainer, p.secondaryContainer),
            'primary/surface (text buttons)': (p.primary, p.surface),
            'secondary/card (owe amounts)': (p.secondary, p.surfaceContainerLow),
            'positive/card (owed amounts)': (p.positive, p.surfaceContainerLow),
            'onError/error': (p.onError, p.error),
          };
          for (final e in pairs.entries) {
            expect(contrast(e.value.$1, e.value.$2), greaterThanOrEqualTo(4.5), reason: e.key);
          }
        });
      }
    }
  });

  for (final spec in AppSpec.all) {
    for (final dark in [false, true]) {
      if (spec.palettes.light == spec.palettes.dark && !dark) continue; // dark-only games
      final mode = dark ? 'dark' : 'light';
      testWidgets('${spec.slug} after $mode', (t) async {
        await pumpThemed(
          t,
          Builder(builder: spec.builder),
          palette: dark ? spec.palettes.dark : spec.palettes.light,
          scaffold: false,
        );
        expect(t.takeException(), isNull);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('specs/${spec.slug}_after_$mode.png'));
      });
    }
    testWidgets('${spec.slug} reflows at 200% text', (t) async {
      await pumpThemed(
        t,
        Builder(builder: spec.builder),
        palette: spec.darkFirst ? spec.palettes.dark : spec.palettes.light,
        scaffold: false,
        textScale: 2,
      );
      expect(t.takeException(), isNull);
      expect(textLayoutProblems(t), isEmpty);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('specs/${spec.slug}_after_text200.png'));
    });
  }

  testWidgets('gallery opens every tab', (t) async {
    await loadTvcFonts();
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const GalleryApp());
    // The States tab's skeleton pulses forever by design, so never pumpAndSettle here.
    await t.pump(const Duration(milliseconds: 400));
    for (final tab in ['States', 'Apps', 'Theme', 'Widgets']) {
      await t.tap(find.text(tab).last);
      await t.pump(const Duration(milliseconds: 400));
    }
    expect(find.text('Primary'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
