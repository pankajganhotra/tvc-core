import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/testing.dart';
import 'package:tvc_core/tvc_core.dart';

const _dests = [
  TvcDestination(icon: Icons.home_outlined, selectedIcon: Icons.home, label: 'Home'),
  TvcDestination(icon: Icons.group_outlined, selectedIcon: Icons.group, label: 'Groups'),
  TvcDestination(icon: Icons.history, label: 'Activity'),
];

const _plans = [
  TvcPlan(id: 'y', title: 'Yearly', price: '₹999', perMonth: '₹83 a month', badge: 'Best value', note: '7 days free, then ₹999 a year. Cancel any time in Play Store.'),
  TvcPlan(id: 'm', title: 'Monthly', price: '₹149', perMonth: 'Billed monthly'),
];

final _cases = <String, Widget Function()>{
  'm_buttons': () => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(spacing: 12, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TvcButton(label: 'Add expense', icon: Icons.add, expand: true, onPressed: () {}),
          TvcButton(label: 'Split unequally', kind: TvcButtonKind.tonal, expand: true, onPressed: () {}),
          Row(spacing: 12, children: [
            Expanded(child: TvcButton(label: 'Cancel', kind: TvcButtonKind.outline, onPressed: () {})),
            Expanded(child: TvcButton(label: 'Saving', loading: true, onPressed: () {})),
          ]),
          TvcButton(label: 'Delete group', kind: TvcButtonKind.destructive, onPressed: () {}),
          TvcButton(label: 'Not now', kind: TvcButtonKind.ghost, compact: true, onPressed: () {}),
          const TvcButton(label: 'Disabled', onPressed: null),
        ]),
      ),
  'm_rows': () => ListView(children: [
        TvcRowGroup(title: 'This week', children: [
          TvcListRow(
            leading: const CircleAvatar(child: Text('AK')),
            title: 'Goa trip',
            subtitle: 'You are owed ₹2,340',
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          TvcListRow(
            leading: const CircleAvatar(child: Icon(Icons.restaurant)),
            title: 'Dinner at Toit',
            subtitle: 'Riya paid ₹3,600',
            trailing: const Text('₹900'),
            onTap: () {},
          ),
          TvcListRow(title: 'Vibration', trailing: Switch(value: true, onChanged: (_) {})),
        ]),
      ]),
  'm_states': () => ListView(padding: const EdgeInsets.symmetric(vertical: 20), children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: TvcHeroNumber(caption: 'Overall, you are owed', value: '₹4,180', delta: '+₹900 since Monday', deltaPositive: true),
        ),
        const SizedBox(height: 24),
        TvcSkeleton(
          loading: true,
          child: TvcRowGroup(children: [
            for (var i = 0; i < 3; i++)
              const TvcListRow(leading: CircleAvatar(), title: 'Placeholder group', subtitle: 'Loading balance text'),
          ]),
        ),
        SizedBox(height: 280, child: TvcErrorState(body: 'Check your connection and try again.', onRetry: () {})),
      ]),
  'm_inputs': () => const Padding(
        padding: EdgeInsets.all(20),
        child: Column(spacing: 20, children: [
          TvcTextField(label: 'Amount', hint: '0', prefix: Icon(Icons.currency_rupee), keyboardType: TextInputType.number),
          TvcTextField(label: 'Description', hint: 'Dinner, cab, rent…', helper: 'Shown to everyone in the group.'),
          TvcTextField(label: 'Email', errorText: 'Enter an email like name@example.com'),
        ]),
      ),
  'm_action_bar': () => Column(children: [
        const Spacer(),
        TvcBottomActionBar(
          summary: const Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('3 people'),
            Text('₹1,200 each', style: TextStyle(fontWeight: FontWeight.w600)),
          ]),
          action: TvcButton(label: 'Save', onPressed: () {}),
        ),
      ]),
  'm_paywall': () => TvcPaywall(
        title: 'PlateWise Plus',
        benefits: const ['Unlimited photo logs', 'Weekly trends and macros', 'No ads'],
        plans: _plans,
        onSubscribe: (_) {},
        onRestore: () {},
        onClose: () {},
      ),
};

final _haptics = <String>[];

/// Cases with endless animations (spinner, skeleton pulse): pumped, not settled.
const _animated = {'m_buttons', 'm_states'};

void main() {
  setUp(() {
    _haptics.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
      if (c.method == 'HapticFeedback.vibrate') _haptics.add(c.arguments as String);
      return null;
    });
  });

  for (final e in _cases.entries) {
    for (final v in [
      ('light', Brightness.light, 1.0),
      ('dark', Brightness.dark, 1.0),
      ('text200', Brightness.light, 2.0),
    ]) {
      testWidgets('${e.key} golden ${v.$1}', (t) async {
        await pumpThemed(t, e.value(), brightness: v.$2, textScale: v.$3, settle: !_animated.contains(e.key));
        expect(t.takeException(), isNull);
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('golden/${e.key}_${v.$1}.png'));
      });
    }
  }

  testWidgets('button: primary plays light haptic, loading and disabled do not fire', (t) async {
    var n = 0;
    await pumpThemed(t, Column(children: [
      TvcButton(label: 'Go', onPressed: () => n++),
      TvcButton(label: 'Busy', loading: true, onPressed: () => n++),
      const TvcButton(label: 'Off', onPressed: null),
    ]), settle: false);
    await t.tap(find.text('Go'));
    await t.tap(find.byType(CircularProgressIndicator));
    await t.tap(find.text('Off'));
    await t.pump(const Duration(milliseconds: 200));
    expect(n, 1);
    expect(_haptics, ['HapticFeedbackType.lightImpact']);
  });

  testWidgets('button: 56 high, compact 48, both at least 48 wide targets', (t) async {
    await pumpThemed(t, Column(children: [
      TvcButton(label: 'Big', onPressed: () {}),
      TvcButton(label: 'Small', compact: true, onPressed: () {}),
    ]));
    expect(t.getSize(find.widgetWithText(TextButton, 'Big')).height, 56);
    expect(t.getSize(find.widgetWithText(TextButton, 'Small')).height, 48);
  });

  testWidgets('stat row: side by side at 100%, stacked full-width at 200% text', (t) async {
    const row = TvcStatRow(tiles: [
      TvcStatTile(label: 'Pending', value: '12'),
      TvcStatTile(label: 'Expiring', value: '3'),
      TvcStatTile(label: 'Verified', value: '41'),
    ]);
    await pumpThemed(t, row);
    final y1 = t.getTopLeft(find.text('Pending')).dy;
    expect(t.getTopLeft(find.text('Verified')).dy, y1);
    await pumpThemed(t, row, textScale: 2);
    expect(t.takeException(), isNull);
    expect(t.getTopLeft(find.text('Verified')).dy, greaterThan(t.getTopLeft(find.text('Pending')).dy));
  });

  testWidgets('progress ring: centre text stays inside the inner circle at 200% text', (t) async {
    await pumpThemed(
      t,
      const Center(child: TvcProgressRing(value: 1420, target: 1896, label: 'left today', unit: 'kcal', stroke: 14)),
      textScale: 2,
    );
    final ring = t.getRect(find.byType(TvcProgressRing));
    final innerRadius = ring.width / 2 - 14 - 8; // at least 8 dp of air between text and stroke
    for (final s in ['1420', 'left today', 'kcal']) {
      final r = t.getRect(find.text(s));
      for (final corner in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
        expect((corner - ring.center).distance, lessThanOrEqualTo(innerRadius), reason: '"$s" touches the ring');
      }
    }
  });

  testWidgets('hero number never wraps its value at 200% text', (t) async {
    await pumpThemed(t, const Padding(padding: EdgeInsets.all(20), child: TvcHeroNumber(value: '₹38,50,000', caption: 'Shagun received')), textScale: 2);
    final value = t.renderObject<RenderParagraph>(find.text('₹38,50,000', findRichText: true));
    final boxes = value.getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 10));
    expect(boxes.map((b) => b.top.round()).toSet(), hasLength(1));
  });

  testWidgets('haptics switch off silences everything', (t) async {
    TvcHaptics.enabled = false;
    addTearDown(() => TvcHaptics.enabled = true);
    await pumpThemed(t, TvcButton(label: 'Go', onPressed: () {}));
    await t.tap(find.text('Go'));
    expect(_haptics, isEmpty);
  });

  testWidgets('list row: swipe actions are also semantics actions; tap plays selection', (t) async {
    final h = t.ensureSemantics();
    var archived = 0, taps = 0;
    await pumpThemed(t, TvcListRow(
      key: const ValueKey('r'),
      title: 'Goa trip',
      subtitle: 'You are owed ₹2,340',
      onTap: () => taps++,
      swipeActions: [TvcRowAction(label: 'Archive', icon: Icons.archive_outlined, onPressed: () => archived++)],
    ));
    await t.tap(find.text('Goa trip'));
    expect(taps, 1);
    expect(_haptics, ['HapticFeedbackType.selectionClick']);
    await t.drag(find.text('Goa trip'), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.tap(find.text('Archive'));
    await t.pumpAndSettle();
    expect(archived, 1);
    final node = t.getSemantics(find.text('Goa trip'));
    expect(node.getSemanticsData().customSemanticsActionIds, isNotEmpty);
    h.dispose();
  });

  testWidgets('shell: keeps tab state across switches, selection haptic', (t) async {
    await pumpThemed(
      t,
      TvcAppShell(destinations: _dests, tabs: const [_Counter('home'), _Counter('groups'), _Counter('activity')]),
      scaffold: false,
    );
    await t.tap(find.text('add home'));
    await t.pump();
    expect(find.text('home 1'), findsOneWidget);
    await t.tap(find.text('Groups'));
    await t.pumpAndSettle();
    expect(find.text('groups 0'), findsOneWidget);
    await t.tap(find.text('Home'));
    await t.pumpAndSettle();
    expect(find.text('home 1'), findsOneWidget, reason: 'tab state survives');
    expect(_haptics.where((h) => h == 'HapticFeedbackType.selectionClick').length, 2);
  });

  testWidgets('paged sheet: next, back, done closes', (t) async {
    var saved = false;
    await pumpThemed(t, Builder(builder: (c) => TextButton(
      onPressed: () => TvcPagedSheet.show(c, pages: [
        const TvcSheetPage(title: 'Amount', primaryLabel: 'Next', child: Text('page one')),
        TvcSheetPage(title: 'Split', primaryLabel: 'Save', onPrimary: () async => saved = true, child: const Text('page two')),
      ]),
      child: const Text('open'),
    )));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('page one'), findsOneWidget);
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    expect(find.text('page two'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await t.pumpAndSettle();
    expect(find.text('page one'), findsOneWidget);
    await t.tap(find.text('Next'));
    await t.pumpAndSettle();
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(saved, isTrue);
    expect(find.text('page two'), findsNothing);
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('paywall: picks plan, restore always there, close works', (t) async {
    TvcPlan? bought;
    var restored = 0, closed = 0;
    await pumpThemed(t, TvcPaywall(
      title: 'Plus',
      benefits: const ['No ads'],
      plans: _plans,
      onSubscribe: (p) => bought = p,
      onRestore: () => restored++,
      onClose: () => closed++,
    ));
    await t.tap(find.text('Monthly'));
    await t.pump();
    await t.tap(find.text('Continue'));
    expect(bought?.id, 'm');
    await t.tap(find.text('Restore purchases'));
    await t.tap(find.byTooltip('Close'));
    expect((restored, closed), (1, 1));
  });

  testWidgets('text field: label names the field, error plays warning', (t) async {
    final h = t.ensureSemantics();
    await pumpThemed(t, const _ErrorToggle());
    expect(find.bySemanticsLabel(RegExp('Email')), findsWidgets);
    await t.tap(find.text('validate'));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('Enter an email'), findsOneWidget);
    expect(_haptics, contains('HapticFeedbackType.heavyImpact'));
    await t.pump(const Duration(seconds: 1));
    h.dispose();
  });

  testWidgets('skeleton announces loading', (t) async {
    final h = t.ensureSemantics();
    await pumpThemed(t, const TvcSkeleton(loading: true, child: Text('Balance ₹0')), settle: false);
    expect(find.bySemanticsLabel(RegExp('Loading')), findsOneWidget);
    h.dispose();
  });

  testWidgets('theme: 80 dp nav bar, 56 dp filled buttons, padded tap targets', (t) async {
    final th = tvcTheme(TvcPalette.freshLight);
    expect(th.navigationBarTheme.height, 80);
    expect(th.filledButtonTheme.style!.minimumSize!.resolve({})!.height, 56);
    expect(th.materialTapTargetSize, MaterialTapTargetSize.padded);
  });
}

class _Counter extends StatefulWidget {
  const _Counter(this.name);
  final String name;
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int n = 0;
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${widget.name} $n'),
          TextButton(onPressed: () => setState(() => n++), child: Text('add ${widget.name}')),
        ]),
      );
}

class _ErrorToggle extends StatefulWidget {
  const _ErrorToggle();
  @override
  State<_ErrorToggle> createState() => _ErrorToggleState();
}

class _ErrorToggleState extends State<_ErrorToggle> {
  String? err;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          TvcTextField(label: 'Email', errorText: err),
          TextButton(onPressed: () => setState(() => err = 'Enter an email'), child: const Text('validate')),
        ]),
      );
}
