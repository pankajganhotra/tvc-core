import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../data/activity_repository.dart';
import '../domain/format.dart';
import '../domain/stats.dart';
import '../domain/track_point.dart';
import '../domain/weekly.dart';
import 'providers.dart';
import 'route_view.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatDate(DateTime utc) {
  final d = utc.toLocal();
  return '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
}

String sportLabel(Sport s) => switch (s) {
  Sport.run => 'Run',
  Sport.ride => 'Ride',
  Sport.walk => 'Walk',
  Sport.hike => 'Hike',
};

String _pace(ActivitySummary a) => a.sport == Sport.ride
    ? formatSpeed(a.avgSpeedMps)
    : formatPace(a.avgSpeedMps);

IconData sportIcon(Sport s) => switch (s) {
  Sport.run => Icons.directions_run,
  Sport.ride => Icons.directions_bike,
  Sport.walk => Icons.directions_walk,
  Sport.hike => Icons.hiking,
};

class HistoryScreen extends ConsumerStatefulWidget {
  /// Injectable clock for tests.
  final DateTime Function() clock;
  const HistoryScreen({super.key, this.clock = DateTime.now});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  Sport? _only;

  @override
  Widget build(BuildContext context) {
    ref.watch(unitsProvider);
    final history = ref.watch(historyProvider);
    final k = context.tvc;
    return Scaffold(
      appBar: AppBar(
        title: const Text('OpenPace'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.tune),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => TvcErrorState(
          body: tvcFriendlyError(e, action: 'load your activities'),
          onRetry: () => ref.invalidate(historyProvider),
        ),
        data: (items) {
          final sports = [for (final s in Sport.values) if (items.any((a) => a.sport == s)) s];
          final only = sports.contains(_only) ? _only : null;
          final shown = [for (final a in items) if (only == null || a.sport == only) a];
          return items.isEmpty
            ? TvcEmptyState(
                illustration: const SizedBox.square(
                  dimension: 200,
                  child: TvcLottie('assets/lottie/route.json'),
                ),
                title: 'No activities yet',
                body: 'Your first run, ride, walk or hike starts here. It is saved on this phone.',
                ctaLabel: 'Start your first activity',
                onCta: () => Navigator.pushNamed(context, '/record'),
              )
            : ListView.builder(
                padding: EdgeInsets.only(
                  bottom: 32,
                  left: k.gutter,
                  right: k.gutter,
                ),
                itemCount: shown.length + 1,
                itemBuilder: (context, i) => i == 0
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Summary(items: items, now: widget.clock()),
                          if (sports.length > 1)
                            Padding(
                              padding: EdgeInsets.only(top: k.sm),
                              child: Wrap(
                                spacing: 8,
                                children: [
                                  ChoiceChip(label: const Text('All'), selected: only == null, onSelected: (_) => setState(() => _only = null)),
                                  for (final s in sports)
                                    ChoiceChip(label: Text(sportLabel(s)), selected: only == s, onSelected: (_) => setState(() => _only = s)),
                                ],
                              ),
                            ),
                        ],
                      )
                    : Padding(
                        padding: EdgeInsets.only(top: k.sm),
                        child: _Row(shown[i - 1]),
                      ),
              );
        },
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.items, required this.now});
  final List<ActivitySummary> items;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final totals = weeklyTotals(items, now);
    final weeks = weeklyDistances(items, now);
    final last = weeks[weeks.length - 2];
    final diff = totals.distanceMeters - last;
    final goal = ref.watch(goalProvider);
    final streak = streakDays(items, now);
    final n = totals.count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: k.sm),
        TvcCard(
          hero: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('This week', style: text.titleMedium)),
                  if (streak > 0)
                    Chip(
                      avatar: Icon(
                        Icons.local_fire_department,
                        size: 18,
                        color: s.secondary,
                      ),
                      label: Text(
                        '$streak ${streak == 1 ? 'day' : 'days'} in a row',
                      ),
                    ),
                ],
              ),
              SizedBox(height: k.md),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatDistance(totals.distanceMeters),
                          style: text.headlineMedium,
                        ),
                        SizedBox(height: k.xs),
                        Text(
                          '${formatDuration(totals.movingSeconds)} · $n ${n == 1 ? 'activity' : 'activities'}',
                          style: text.bodyMedium?.copyWith(
                            color: s.onSurfaceVariant,
                          ),
                        ),
                        SizedBox(height: k.xs),
                        Text(
                          last == 0
                              ? 'Nothing logged last week'
                              : '${diff >= 0 ? '+' : '−'}${formatDistance(diff.abs())} vs last week',
                          style: text.bodyMedium?.copyWith(
                            color: diff >= 0 ? s.primary : s.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: k.md),
                  goal > 0
                      ? GestureDetector(
                          onTap: () => showGoalSheet(context, ref),
                          child: TvcProgressRing(
                            value: totals.distanceMeters,
                            target: goal,
                            size: 124,
                            stroke: 12,
                            semanticsLabel:
                                '${(totals.distanceMeters / goal * 100).round()} percent of your ${formatDistance(goal)} weekly goal. Tap to change.',
                            centre: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${(totals.distanceMeters / goal * 100).round()}%',
                                style: text.titleLarge,
                              ),
                            ),
                          ),
                        )
                      : TvcButton(
                          label: 'Set goal',
                          compact: true,
                          kind: TvcButtonKind.tonal,
                          icon: Icons.flag_outlined,
                          onPressed: () => showGoalSheet(context, ref),
                        ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: k.md),
        TvcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Last 12 weeks', style: text.titleMedium),
              SizedBox(height: k.md),
              WeekBars(weeks: weeks),
            ],
          ),
        ),
        SizedBox(height: k.xl),
        Semantics(
          header: true,
          child: Text('Activities', style: text.titleLarge),
        ),
      ],
    );
  }
}

/// Twelve weekly bars, this week last and in the brand colour.
class WeekBars extends StatelessWidget {
  const WeekBars({super.key, required this.weeks});
  final List<double> weeks;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final top = weeks.reduce((a, b) => a > b ? a : b);
    final total = weeks.fold<double>(0, (a, b) => a + b);
    return Semantics(
      label:
          'Distance for each of the last 12 weeks. ${formatDistance(total)} in total.',
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < weeks.length; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  Expanded(
                    child: Container(
                      height:
                          96 *
                          (top == 0 ? 0.04 : (weeks[i] / top).clamp(0.04, 1.0)),
                      decoration: BoxDecoration(
                        color: i == weeks.length - 1
                            ? s.primary
                            : s.primary.withValues(alpha: 0.3),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '12 weeks ago',
                  overflow: TextOverflow.ellipsis,
                  style: text.labelMedium?.copyWith(color: s.onSurfaceVariant),
                ),
              ),
              Text(
                'Now',
                style: text.labelMedium?.copyWith(color: s.onSurfaceVariant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Ask for the weekly goal in kilometres.
Future<void> showGoalSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _GoalSheet(),
  );
}

class _GoalSheet extends ConsumerStatefulWidget {
  const _GoalSheet();
  @override
  ConsumerState<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends ConsumerState<_GoalSheet> {
  late final _c = TextEditingController(
    text: ref.read(goalProvider) > 0
        ? toUnit(ref.read(goalProvider)).toStringAsFixed(0)
        : '',
  );
  String? _err;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final v = double.tryParse(_c.text.trim());
    if (v == null || v <= 0 || v > 1000) {
      setState(() => _err = 'Enter a distance between 1 and 1000 $unitName, like 30');
      return;
    }
    final nav = Navigator.of(context);
    ref
        .read(goalProvider.notifier)
        .set(v * unitMeters); // state updates now; saving continues behind
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        k.gutter,
        0,
        k.gutter,
        MediaQuery.viewInsetsOf(context).bottom + k.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Weekly goal', style: Theme.of(context).textTheme.titleLarge),
          SizedBox(height: k.lg),
          TvcTextField(
            label: 'Distance per week ($unitName)',
            controller: _c,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            errorText: _err,
            onChanged: (_) => setState(() => _err = null),
          ),
          SizedBox(height: k.md),
          Wrap(
            spacing: 8,
            children: [
              for (final v in [10, 20, 30, 50])
                ActionChip(
                  label: Text('$v $unitName'),
                  onPressed: () => setState(() => _c.text = '$v'),
                ),
            ],
          ),
          SizedBox(height: k.xl),
          TvcButton(label: 'Save goal', expand: true, onPressed: _save),
          if (ref.read(goalProvider) > 0)
            TvcButton(
              label: 'Remove goal',
              kind: TvcButtonKind.ghost,
              expand: true,
              onPressed: () async {
                final nav = Navigator.of(context);
                ref.read(goalProvider.notifier).set(0);
                nav.pop();
              },
            ),
        ],
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  final ActivitySummary a;
  const _Row(this.a);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final thumb = ref.watch(thumbProvider(a.id)).value ?? const [];
    final title = a.title.isEmpty ? sportLabel(a.sport) : a.title;
    return TvcCard(
      onTap: () => Navigator.pushNamed(context, '/activity/${a.id}'),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 64,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: s.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
              ),
              child: thumb.length < 2
                  ? Icon(sportIcon(a.sport), color: s.onSurfaceVariant)
                  : CustomPaint(
                      painter: RoutePainter(
                        series: thumb,
                        selected: null,
                        markEvery: unitMeters,
                        line: s.primary,
                        start: s.onSurface,
                        ink: s.onSurface,
                        paper: s.surfaceContainerHigh,
                        accent: s.secondary,
                        contour: s.outlineVariant,
                        textStyle: text.labelSmall ?? const TextStyle(),
                        thumb: true,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  formatDate(a.startedAt),
                  style: text.bodySmall?.copyWith(color: s.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatDistance(a.distanceMeters)} · ${formatDuration(a.movingSeconds)} · ${_pace(a)}',
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
