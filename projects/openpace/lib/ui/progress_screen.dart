import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../domain/format.dart';
import '../domain/records.dart';
import '../domain/track_point.dart';
import 'history_screen.dart';
import 'providers.dart';
import 'training_calendar.dart';

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

class ProgressScreen extends ConsumerStatefulWidget {
  /// Injectable clock for tests.
  final DateTime Function() clock;
  const ProgressScreen({super.key, this.clock = DateTime.now});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  Sport? _sport;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyProvider);
    final records = ref.watch(recordsProvider);
    final k = context.tvc;
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => TvcErrorState(
          body: tvcFriendlyError(e, action: 'load your progress'),
          onRetry: () => ref.invalidate(historyProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return TvcEmptyState(
              illustration: Icon(
                Icons.emoji_events_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: 'Your bests will appear here',
              body: 'Finish an activity and your fastest times and totals show up.',
              ctaLabel: 'Start an activity',
              onCta: () => Navigator.pushNamed(context, '/record'),
            );
          }
          final sports = [
            for (final s in Sport.values)
              if (items.any((a) => a.sport == s)) s,
          ];
          final sport = sports.contains(_sport) ? _sport! : sports.first;
          final now = widget.clock();
          return ListView(
            padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.xl),
            children: [
              if (sports.length > 1)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final s in sports)
                      ChoiceChip(
                        label: Text(sportLabel(s)),
                        selected: s == sport,
                        onSelected: (_) => setState(() => _sport = s),
                      ),
                  ],
                ),
              SizedBox(height: k.md),
              TrainingCalendar(items: [for (final a in items) if (a.sport == sport) a], now: now),
              SizedBox(height: k.md),
              TvcButton(
                label: 'See all your routes',
                icon: Icons.route_outlined,
                kind: TvcButtonKind.tonal,
                expand: true,
                onPressed: () => Navigator.pushNamed(context, '/routes'),
              ),
              SizedBox(height: k.xl),
              Text('Personal bests', style: Theme.of(context).textTheme.titleLarge),
              SizedBox(height: k.sm),
              records.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => TvcErrorState(
                  body: tvcFriendlyError(e, action: 'work out your bests'),
                  onRetry: () => ref.invalidate(recordsProvider),
                ),
                data: (m) => _Bests(records: m[sport]),
              ),
              SizedBox(height: k.xl),
              Text(
                '${now.year} by month',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              SizedBox(height: k.sm),
              TvcCard(child: _MonthBars(totals: monthTotals(items, now.year))),
              SizedBox(height: k.xl),
              Text('Year totals', style: Theme.of(context).textTheme.titleLarge),
              SizedBox(height: k.sm),
              for (final e in yearTotals(items).entries)
                Padding(
                  padding: EdgeInsets.only(bottom: k.sm),
                  child: TvcCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${e.key}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              formatDistance(e.value.distanceMeters),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              '${formatDuration(e.value.movingSeconds)} · ${e.value.count} ${e.value.count == 1 ? 'activity' : 'activities'}',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Bests extends StatelessWidget {
  const _Bests({required this.records});
  final SportRecords? records;

  @override
  Widget build(BuildContext context) {
    final r = records;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final k = context.tvc;
    if (r == null) return const SizedBox.shrink();
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.bodyLarge)),
          Text(value, style: text.titleMedium),
        ],
      ),
    );
    final rows = <Widget>[
      for (final d in recordDistances)
        if (r.best[d] != null)
          row(recordLabel(d), formatDuration(r.best[d]!.round())),
      row('Longest', formatDistance(r.longestMeters)),
      row('Highest climb', '${r.highestClimbMeters.round()} m'),
    ];
    return TvcCard(
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: s.outlineVariant),
            rows[i],
          ],
          if (r.best.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: k.sm),
              child: Text(
                'Times for 400 m up to a marathon appear once an activity is long enough.',
                style: text.bodyMedium?.copyWith(color: s.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthBars extends StatelessWidget {
  const _MonthBars({required this.totals});
  final List<PeriodTotals> totals;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final top = totals.fold<double>(0, (a, t) => t.distanceMeters > a ? t.distanceMeters : a);
    final total = totals.fold<double>(0, (a, t) => a + t.distanceMeters);
    return Semantics(
      label: 'Distance for each month this year. ${formatDistance(total)} in total.',
      excludeSemantics: true,
      child: Column(
        children: [
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 12; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: 96 * (top == 0 ? 0.04 : (totals[i].distanceMeters / top).clamp(0.04, 1.0)),
                      decoration: BoxDecoration(
                        color: totals[i].count == 0
                            ? s.primary.withValues(alpha: 0.15)
                            : s.primary,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < 12; i++)
                Expanded(
                  child: Text(
                    _monthNames[i][0],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: text.labelMedium?.copyWith(color: s.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
