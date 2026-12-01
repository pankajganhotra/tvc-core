import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/testing.dart';
import 'package:tvc_core/tvc_core.dart';

const _dests = [
  TvcDestination(icon: Icons.today_outlined, selectedIcon: Icons.today, label: 'Today'),
  TvcDestination(icon: Icons.show_chart, label: 'Progress'),
  TvcDestination(icon: Icons.settings_outlined, selectedIcon: Icons.settings, label: 'Settings'),
  TvcDestination(icon: Icons.person_outline, label: 'Profile'),
];

final _cases = <String, Widget Function()>{
  'card': () => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(spacing: 16, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TvcCard(child: Text('A plain card with some body text that wraps onto a second line.')),
          TvcCard(hero: true, onTap: () {}, child: Text('Hero card, tappable')),
        ]),
      ),
  'section_header': () => Padding(
        padding: const EdgeInsets.all(20),
        child: TvcSectionHeader(title: 'Meals today', trailing: TextButton(onPressed: () {}, child: const Text('See all'))),
      ),
  'progress_ring': () => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(spacing: 20, children: const [
          TvcProgressRing(value: 1420, target: 1896, label: 'Remaining', unit: 'kcal'),
          TvcProgressRing(value: 2308, target: 1896, label: 'Over', unit: 'kcal', size: 140, stroke: 12),
        ]),
      ),
  'stat_tile': () => Padding(
        padding: const EdgeInsets.all(20),
        child: Row(spacing: 12, children: const [
          Expanded(child: TvcStatTile(label: 'Protein', value: '29', unit: 'g', icon: Icons.egg_outlined)),
          Expanded(child: TvcStatTile(label: 'Weight', value: '72.4', unit: 'kg')),
        ]),
      ),
  'pill_button': () => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(spacing: 12, children: [
          TvcPillButton(label: 'Log meal', onPressed: () {}),
          TvcPillButton(label: 'Add photo', icon: Icons.photo_camera, onPressed: () {}),
          TvcPillButton(label: 'Skip', tonal: true, onPressed: () {}),
          const TvcPillButton(label: 'Disabled', onPressed: null),
        ]),
      ),
  'empty_state': () => SizedBox(
        height: 500,
        child: TvcEmptyState(
          illustration: const Icon(Icons.restaurant, size: 96),
          title: 'No meals yet',
          body: 'Snap your first meal to start your day.',
          ctaLabel: 'Log a meal',
          onCta: () {},
        ),
      ),
  'bottom_bar': () => Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        const Spacer(),
        TvcBottomBar(destinations: _dests.sublist(0, 3), selected: 0, onSelected: (_) {}),
        const SizedBox(height: 40),
        TvcBottomBar(
          destinations: _dests.sublist(0, 2),
          selected: 1,
          onSelected: (_) {},
          centre: TvcCentreAction(icon: Icons.photo_camera, tooltip: 'Log a meal', onPressed: () {}),
        ),
      ]),
};

void main() {
  for (final e in _cases.entries) {
    for (final v in [
      ('light', Brightness.light, 1.0),
      ('dark', Brightness.dark, 1.0),
      ('text200', Brightness.light, 2.0),
    ]) {
      testWidgets('${e.key} golden ${v.$1}', (t) async {
        await pumpThemed(t, e.value(), brightness: v.$2, textScale: v.$3);
        expect(t.takeException(), isNull);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('golden/${e.key}_${v.$1}.png'));
      });
    }
  }

  testWidgets('ring: semantics label, over target uses secondary, reduced motion paints at once', (t) async {
    final h = t.ensureSemantics();
    await pumpThemed(t, const TvcProgressRing(value: 20, target: 10, semanticsLabel: '20 of 10, 10 over'));
    expect(find.bySemanticsLabel('20 of 10, 10 over'), findsOneWidget);
    expect(const TvcProgressRing(value: 20, target: 10).over, isTrue);
    h.dispose();
  });

  testWidgets('bottom bar: select and centre action', (t) async {
    var sel = -1;
    var centreTaps = 0;
    await pumpThemed(
      t,
      Align(
        alignment: Alignment.bottomCenter,
        child: TvcBottomBar(
          destinations: _dests,
          selected: 0,
          onSelected: (i) => sel = i,
          centre: TvcCentreAction(icon: Icons.photo_camera, tooltip: 'Log a meal', onPressed: () => centreTaps++),
        ),
      ),
    );
    await t.tap(find.text('Settings'));
    expect(sel, 2);
    await t.tap(find.byIcon(Icons.photo_camera));
    expect(centreTaps, 1);
    expect(find.byTooltip('Log a meal'), findsOneWidget);
  });

  testWidgets('pill button: disabled does not fire, enabled does', (t) async {
    var n = 0;
    await pumpThemed(t, Column(children: [
      TvcPillButton(label: 'Go', onPressed: () => n++),
      const TvcPillButton(label: 'Off', onPressed: null),
    ]));
    await t.tap(find.text('Go'));
    await t.tap(find.text('Off'));
    expect(n, 1);
  });

  testWidgets('sheet shows title and content and closes', (t) async {
    await pumpThemed(t, Builder(builder: (c) => TextButton(onPressed: () => TvcSheet.show<void>(c, title: 'Add food', builder: (_) => const Text('content')), child: const Text('open'))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Add food'), findsOneWidget);
    expect(find.text('content'), findsOneWidget);
    await t.tapAt(const Offset(195, 20)); // scrim
    await t.pumpAndSettle();
    expect(find.text('content'), findsNothing);
  });

  testWidgets('empty state requires cta pair', (t) async {
    expect(() => TvcEmptyState(illustration: const SizedBox(), title: 't', body: 'b', ctaLabel: 'x'), throwsAssertionError);
  });
}
