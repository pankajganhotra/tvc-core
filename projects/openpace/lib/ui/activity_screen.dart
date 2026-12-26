import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../data/activity_repository.dart';
import '../domain/format.dart';
import '../domain/splits.dart' as sp;
import '../domain/track_point.dart';
import 'data_screen.dart' show shareActivityGpx;
import 'history_screen.dart' show formatDate, sportLabel;
import 'providers.dart';
import 'route_view.dart';
import 'scrub_chart.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    ref.watch(unitsProvider);
    final detail = ref.watch(activityDetailProvider(widget.id));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          detail.value?.summary.title.isNotEmpty == true
              ? detail.value!.summary.title
              : 'Activity',
        ),
        actions: [
          if (detail.value != null) ...[
            IconButton(
              tooltip: 'Share GPX',
              icon: const Icon(Icons.ios_share),
              onPressed: () => shareActivityGpx(
                context,
                ref,
                detail.value!.summary,
              ),
            ),
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _edit(detail.value!.summary),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(detail.value!),
            ),
          ],
        ],
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => TvcErrorState(
          body: tvcFriendlyError(e, action: 'open this activity'),
          onRetry: () => ref.invalidate(activityDetailProvider(widget.id)),
        ),
        data: (d) => d == null
            ? const TvcEmptyState(
                illustration: Icon(Icons.search_off, size: 56),
                title: 'Activity not found',
                body: 'It may have been deleted.',
              )
            : _body(context, d),
      ),
    );
  }

  Widget _body(BuildContext context, ActivityDetail d) {
    final a = d.summary;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isRide = a.sport == Sport.ride;
    final k = context.tvc;
    final s = d.series;
    final hasAlt = s.any((p) => p.altitude != null);
    final sel = _selected != null && _selected! < s.length
        ? s[_selected!]
        : null;
    String speedText(double v) => isRide ? formatSpeed(v) : formatPace(v);
    return ListView(
      padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.xxxl),
      children: [
        Text(
          '${sportLabel(a.sport)} · ${formatDate(a.startedAt)}',
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        SizedBox(height: k.md),
        if (s.length >= 2)
          RouteView(
            series: s,
            selected: _selected,
            markEvery: unitMeters,
            markLabel: unitName,
          )
        else
          const TvcCard(
            child: Text('No route was recorded for this activity.'),
          ),
        if (sel != null) ...[
          SizedBox(height: k.sm),
          Text(
            '${formatDistance(sel.distance)} · ${formatDuration(sel.seconds)}',
            style: text.titleMedium,
            textAlign: TextAlign.center,
          ),
        ],
        SizedBox(height: k.lg),
        TvcStatRow(
          tiles: [
            TvcStatTile(
              label: 'Distance',
              value: formatDistance(a.distanceMeters),
            ),
            TvcStatTile(
              label: 'Moving time',
              value: formatDuration(a.movingSeconds),
            ),
          ],
        ),
        SizedBox(height: k.md),
        TvcStatRow(
          tiles: [
            TvcStatTile(
              label: isRide ? 'Avg speed' : 'Avg pace',
              value: speedText(a.avgSpeedMps).split(' ').first,
              unit: speedText(a.avgSpeedMps).split(' ').last,
            ),
            TvcStatTile(
              label: 'Climb',
              value: '${a.elevationGainMeters.round()} m',
            ),
          ],
        ),
        if (a.notes.trim().isNotEmpty) ...[
          SizedBox(height: k.lg),
          TvcCard(child: Text(a.notes, style: text.bodyLarge)),
        ],
        if (s.length >= 2) ...[
          SizedBox(height: k.xl),
          TvcCard(
            child: ScrubChart(
              title: isRide ? 'Speed' : 'Pace',
              xs: [for (final p in s) p.distance],
              values: [for (final p in s) p.speedMps > 0.3 ? p.speedMps : null],
              formatY: speedText,
              invertLabels: false,
              selected: _selected,
              onSelect: (i) => setState(() => _selected = i),
            ),
          ),
          if (hasAlt) ...[
            SizedBox(height: k.md),
            TvcCard(
              child: ScrubChart(
                title: 'Elevation',
                xs: [for (final p in s) p.distance],
                values: [for (final p in s) p.altitude],
                formatY: (v) => '${v.round()} m',
                selected: _selected,
                onSelect: (i) => setState(() => _selected = i),
              ),
            ),
          ],
        ],
        if (d.splits.isNotEmpty) ...[
          SizedBox(height: k.xl),
          Semantics(
            header: true,
            child: Text('Splits', style: text.titleLarge),
          ),
          SizedBox(height: k.md),
          SplitBars(splits: d.splits, isRide: isRide),
        ],
      ],
    );
  }

  Future<void> _edit(ActivitySummary a) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => EditSheet(summary: a),
    );
    if (saved == true) {
      ref.invalidate(activityDetailProvider(widget.id));
    }
  }

  Future<void> _delete(ActivityDetail d) async {
    final repo = ref.read(repositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final pts = await repo.points(d.summary.id);
    await repo.delete(d.summary.id);
    nav.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Activity deleted'),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => repo.restore(d.summary, pts),
          ),
        ),
      );
  }
}

/// One bar per split, longer = faster. The fastest full split is marked.
class SplitBars extends StatelessWidget {
  const SplitBars({super.key, required this.splits, required this.isRide});
  final List<sp.Split> splits;
  final bool isRide;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    double speed(sp.Split p) => p.seconds == 0 ? 0 : p.meters / p.seconds;
    final speeds = [for (final p in splits) speed(p)];
    final full = [
      for (var i = 0; i < splits.length; i++)
        if (splits[i].meters >= unitMeters * 0.999) i,
    ];
    final pool = full.isEmpty ? List.generate(splits.length, (i) => i) : full;
    var fastest = pool.first;
    for (final i in pool) {
      if (speeds[i] > speeds[fastest]) fastest = i;
    }
    final top = speeds.reduce((a, b) => a > b ? a : b);
    return Column(
      children: [
        for (var i = 0; i < splits.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Semantics(
              label:
                  'Split ${splits[i].index}, ${isRide ? formatSpeed(speeds[i]) : formatPace(speeds[i])}${i == fastest ? ', fastest' : ''}',
              excludeSemantics: true,
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text('${splits[i].index}', style: text.labelLarge),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final w = top == 0
                            ? 0.0
                            : c.maxWidth * (speeds[i] / top);
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: AnimatedContainer(
                            duration: TvcMotion.standard,
                            height: 28,
                            width: w < 8 ? 8 : w,
                            decoration: BoxDecoration(
                              color: i == fastest
                                  ? s.primary
                                  : s.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 92,
                    child: Text(
                      isRide
                          ? formatSpeed(speeds[i])
                          : formatPace(speeds[i]).replaceAll(' /$unitName', ''),
                      textAlign: TextAlign.end,
                      style: text.titleSmall?.copyWith(
                        color: i == fastest ? s.primary : null,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 76,
                    child: i == fastest
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              'Fastest',
                              textAlign: TextAlign.end,
                              style: text.labelMedium?.copyWith(
                                color: s.primary,
                              ),
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class EditSheet extends ConsumerStatefulWidget {
  const EditSheet({super.key, required this.summary});
  final ActivitySummary summary;

  @override
  ConsumerState<EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends ConsumerState<EditSheet> {
  late final _title = TextEditingController(text: widget.summary.title);
  late final _notes = TextEditingController(text: widget.summary.notes);
  late Sport _sport = widget.summary.sport;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final nav = Navigator.of(context);
    final ok = await TvcFeedback.run(
      context,
      () => ref
          .read(repositoryProvider)
          .update(
            widget.summary.id,
            title: _title.text.trim(),
            notes: _notes.text.trim(),
            sport: _sport,
          ),
      success: 'Saved',
      action: 'save your changes',
    );
    if (!mounted) return;
    if (ok) {
      nav.pop(true);
    } else {
      setState(() => _busy = false);
    }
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
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TvcTextField(
              label: 'Title',
              controller: _title,
              textInputAction: TextInputAction.next,
            ),
            SizedBox(height: k.lg),
            TvcTextField(
              label: 'Notes',
              controller: _notes,
              maxLines: 4,
              hint: 'How did it feel?',
            ),
            SizedBox(height: k.lg),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in Sport.values)
                  ChoiceChip(
                    label: Text(sportLabel(s)),
                    selected: _sport == s,
                    onSelected: (_) => setState(() => _sport = s),
                  ),
              ],
            ),
            SizedBox(height: k.xl),
            TvcButton(
              label: 'Save',
              expand: true,
              loading: _busy,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
