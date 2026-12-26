import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tvc_core/tvc_core.dart';

import '../domain/format.dart';
import '../recording/permissions.dart';
import 'providers.dart';

const openPacePages = [
  TvcOnboardingPage(
    icon: Icons.route_outlined,
    illustration: TvcLottie('assets/lottie/route.json'),
    title: 'See every route you take',
    body: 'Record a run, ride, walk or hike and watch the line draw itself as you go.',
  ),
  TvcOnboardingPage(
    icon: Icons.record_voice_over_outlined,
    illustration: TvcLottie('assets/lottie/splits.json'),
    title: 'Hear how you are doing',
    body: 'A voice tells you your time and pace as each split goes by, so the phone can stay in your pocket.',
  ),
  TvcOnboardingPage(
    icon: Icons.lock_outline,
    illustration: TvcLottie('assets/lottie/yours.json'),
    title: 'Your routes stay yours',
    body: 'There is no account. Your activities are kept on this phone, and you can take them with you as files.',
  ),
];

/// The first launch: three pages, then one page to set things up. After that, only [child].
class FirstRun extends StatelessWidget {
  const FirstRun({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      TvcOnboardingGate(pages: openPacePages, child: SetupGate(child: child));
}

class SetupGate extends StatefulWidget {
  const SetupGate({super.key, required this.child});
  final Widget child;

  static const doneKey = 'setup_done';

  @override
  State<SetupGate> createState() => _SetupGateState();
}

class _SetupGateState extends State<SetupGate> {
  bool? _done;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _done = p.getBool(SetupGate.doneKey) ?? false);
    });
  }

  void _finish() {
    setState(() => _done = true);
    SharedPreferences.getInstance().then((p) => p.setBool(SetupGate.doneKey, true));
  }

  @override
  Widget build(BuildContext context) => switch (_done) {
    null => const Scaffold(body: SizedBox.expand()),
    true => widget.child,
    false => SetupScreen(onDone: _finish),
  };
}

/// Units, a weekly goal and the location question, each with its reason. Nothing here is required.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  PermissionOutcome? _location;
  bool _asking = false;

  Future<void> _allow() async {
    setState(() => _asking = true);
    final r = await ref.read(permissionGateProvider).ensure();
    if (mounted) {
      setState(() {
        _location = r;
        _asking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(unitsProvider);
    final goal = ref.watch(goalProvider);
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: s.onSurfaceVariant);
    final on = _location == PermissionOutcome.granted || _location == PermissionOutcome.serviceOff;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(k.gutter, k.xl, k.gutter, k.lg),
                children: [
                  Semantics(
                    header: true,
                    child: Text('Make it yours', style: text.headlineMedium),
                  ),
                  SizedBox(height: k.xs),
                  Text('You can change all of this later.', style: muted),
                  SizedBox(height: k.xl),
                  Text('Distance in', style: text.titleMedium),
                  SizedBox(height: k.sm),
                  SegmentedButton<Units>(
                    segments: const [
                      ButtonSegment(value: Units.km, label: Text('Kilometres')),
                      ButtonSegment(value: Units.mi, label: Text('Miles')),
                    ],
                    selected: {u},
                    onSelectionChanged: (v) {
                      // A goal of 20 stays 20 in the new unit.
                      final n = goal / unitMeters;
                      ref.read(unitsProvider.notifier).set(v.first);
                      if (goal > 0) ref.read(goalProvider.notifier).set(n.roundToDouble() * unitMeters);
                    },
                  ),
                  SizedBox(height: k.xl),
                  Text('A goal for each week', style: text.titleMedium),
                  SizedBox(height: k.sm),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final v in [0, 10, 20, 30, 50])
                        ChoiceChip(
                          label: Text(v == 0 ? 'No goal' : '$v $unitName'),
                          selected: (goal / unitMeters).round() == v,
                          onSelected: (_) => ref.read(goalProvider.notifier).set(v * unitMeters),
                        ),
                    ],
                  ),
                  SizedBox(height: k.xl),
                  TvcCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(on ? Icons.check_circle : Icons.location_on_outlined, color: on ? s.primary : s.onSurface),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(on ? 'Location is allowed' : 'Location, only while you record', style: text.titleMedium),
                            ),
                          ],
                        ),
                        SizedBox(height: k.sm),
                        Text(
                          switch (_location) {
                            PermissionOutcome.granted => 'You are ready to record.',
                            PermissionOutcome.serviceOff => 'Location is switched off on this phone. Switch it on before you record.',
                            PermissionOutcome.denied || PermissionOutcome.permanentlyDenied => 'Without it there is no route or distance. OpenPace asks again when you record.',
                            null => 'It draws your route and measures your distance. A notification shows while a recording runs.',
                          },
                          style: muted,
                        ),
                        if (!on) ...[
                          SizedBox(height: k.md),
                          TvcButton(label: 'Allow location', kind: TvcButtonKind.tonal, expand: true, onPressed: _asking ? null : _allow),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.lg),
              child: TvcButton(label: 'Open my log', expand: true, onPressed: widget.onDone),
            ),
          ],
        ),
      ),
    );
  }
}
