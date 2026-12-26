import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../data/activity_repository.dart';
import '../domain/format.dart';
import '../domain/track_point.dart';
import '../domain/weekly.dart';
import 'providers.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
];

String formatDate(DateTime utc) {
  final d = utc.toLocal();
  return '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
}

String _sportLabel(Sport s) => switch (s) {
  Sport.run => 'Run',
  Sport.ride => 'Ride',
  Sport.walk => 'Walk',
  Sport.hike => 'Hike',
};

String _defaultTitle(ActivitySummary a) => _sportLabel(a.sport);

String _pace(ActivitySummary a) => a.sport == Sport.ride
    ? formatSpeed(a.avgSpeedMps)
    : formatPace(a.avgSpeedMps);

class HistoryScreen extends ConsumerWidget {
  /// Injectable clock for tests.
  final DateTime Function() clock;
  const HistoryScreen({super.key, this.clock = DateTime.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('OpenPace')),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => TvcErrorState(
          body: tvcFriendlyError(e, action: 'load your activities'),
          onRetry: () => ref.invalidate(historyProvider),
        ),
        data: (items) => items.isEmpty
            ? TvcEmptyState(
                illustration: Icon(
                  Icons.directions_run,
                  size: 64,
                  color: Theme.of(context).colorScheme.primary,
                ),
                title: 'No activities yet',
                body: 'Record your first run, ride, walk or hike. It is saved on this phone.',
                ctaLabel: 'Record',
                onCta: () => Navigator.pushNamed(context, '/record'),
              )
            : ListView.builder(
                itemCount: items.length + 1,
                itemBuilder: (context, i) => i == 0
                    ? _WeeklyCard(weeklyTotals(items, clock()))
                    : _Row(items[i - 1]),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pushNamed(context, '/record'),
        icon: const Icon(Icons.fiber_manual_record),
        label: const Text('Record'),
      ),
    );
  }
}

class _WeeklyCard extends StatelessWidget {
  final WeeklyTotals totals;
  const _WeeklyCard(this.totals);

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    final n = totals.count;
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('This week', style: style.titleMedium),
            const SizedBox(height: 8),
            Text(
              '${formatDistance(totals.distanceMeters)} · '
              '${formatDuration(totals.movingSeconds)} · '
              '$n ${n == 1 ? 'activity' : 'activities'}',
              style: style.titleLarge,
            ),
            for (final e in totals.bySport.entries)
              if (e.value.count > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${_sportLabel(e.key)}: ${formatDistance(e.value.distanceMeters)}'
                    ' · ${formatDuration(e.value.movingSeconds)}'
                    ' · ${e.value.count}',
                    style: style.bodyMedium,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final ActivitySummary a;
  const _Row(this.a);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(a.title.isEmpty ? _defaultTitle(a) : a.title),
      subtitle: Text(
        '${formatDate(a.startedAt)} · ${formatDistance(a.distanceMeters)} · '
        '${formatDuration(a.movingSeconds)} · ${_pace(a)}',
      ),
      // Task 8 registers '/activity/<id>' via onGenerateRoute; until then the
      // push falls back to Flutter's default unknown-route handling.
      onTap: () => Navigator.pushNamed(context, '/activity/${a.id}'),
    );
  }
}
