import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/testing.dart';
import 'package:tvc_core/tvc_core.dart';

void main() {
  test('no text style in tvcTheme is under 16px', () {
    for (final p in [TvcPalette.freshLight, TvcPalette.freshDark]) {
      final t = tvcTheme(p).textTheme;
      for (final s in [t.displayLarge, t.displayMedium, t.displaySmall, t.headlineLarge, t.headlineMedium, t.headlineSmall, t.titleLarge, t.titleMedium, t.titleSmall, t.bodyLarge, t.bodyMedium, t.bodySmall, t.labelLarge, t.labelMedium, t.labelSmall]) {
        expect(s!.fontSize, greaterThanOrEqualTo(16));
      }
    }
  });
  test('tvcTheme builds an explicit scheme and carries TvcTokens', () {
    final t = tvcTheme(TvcPalette.freshLight);
    expect(t.colorScheme.primary, const Color(0xFF1F6B4A));
    expect(t.extension<TvcTokens>()!.cardShadow, isNotEmpty);
    expect(tvcTheme(TvcPalette.freshDark).extension<TvcTokens>()!.cardShadow, isEmpty);
    expect(t.textTheme.displayLarge!.fontFamily, 'packages/tvc_core/PlusJakartaSans');
    expect(t.textTheme.bodyLarge!.fontFamily, 'packages/tvc_core/Inter');
  });

  test('TvcTokens lerp and copyWith', () {
    const a = TvcTokens();
    final b = a.copyWith(radiusLg: 14, md: 20);
    final mid = a.lerp(b, 0.5);
    expect(mid.radiusLg, 19);
    expect(mid.md, 16);
    expect(a.spring.transform(0.5), greaterThan(0.5)); // overshoot curve
  });

  test('deprecated tvcSeedTheme still works', () {
    // ignore: deprecated_member_use_from_same_package
    expect(tvcSeedTheme(Colors.green, brightness: Brightness.dark).brightness, Brightness.dark);
  });

  testWidgets('context.tvc and tvcReduceMotion', (t) async {
    late TvcTokens k;
    late bool reduce;
    await pumpThemed(t, Builder(builder: (c) {
      k = c.tvc;
      reduce = tvcReduceMotion(c);
      return const SizedBox();
    }));
    expect(k.gutter, 20);
    expect(reduce, isFalse);
  });

  for (final b in Brightness.values) {
    testWidgets('component gallery golden ${b.name}', (t) async {
      await pumpThemed(
        t,
        Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
            Builder(builder: (c) => Text('Fresh Plate 1,896', style: Theme.of(c).textTheme.headlineMedium)),
            const Text('Body text in Inter 400'),
            FilledButton(onPressed: () {}, child: const Text('Filled')),
            OutlinedButton(onPressed: () {}, child: const Text('Outlined')),
            const FilledButton(onPressed: null, child: Text('Disabled')),
            const Wrap(spacing: 8, children: [Chip(label: Text('Off')), Chip(label: Text('Chip'))]),
            const TextField(decoration: InputDecoration(labelText: 'Label', hintText: 'Hint')),
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Card'))),
          ])),
        ),
        brightness: b,
      );
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('golden/theme_gallery_${b.name}.png'));
    });
  }
}
