import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../data/activity_repository.dart';
import '../domain/format.dart';
import '../domain/gpx.dart';
import '../domain/track_filter.dart';
import 'providers.dart';

String _fileSafe(String s) {
  final t = s.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  return t.isEmpty ? 'activity' : t;
}

Future<GpxTrack> _track(ActivityRepository repo, ActivitySummary a) async {
  final pts = filterTrack(await repo.points(a.id), a.sport);
  return GpxTrack(a.title, a.sport, pts);
}

void _say(BuildContext context, String m) {
  if (m.isEmpty) return; // the share sheet opened, or nothing was picked
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));
}

/// Writes one activity as a GPX file and opens the share sheet.
Future<void> shareActivityGpx(
  BuildContext context,
  WidgetRef ref,
  ActivitySummary a,
) async {
  final repo = ref.read(repositoryProvider);
  final io = ref.read(dataIoProvider);
  try {
    final t = await _track(repo, a);
    final day = a.startedAt.toLocal().toIso8601String().substring(0, 10);
    await io.shareGpx('${_fileSafe(a.title)}-$day.gpx', toGpx([t]));
  } catch (e) {
    if (context.mounted) {
      _say(context, tvcFriendlyError(e, action: 'share this activity'));
    }
  }
}

class DataScreen extends ConsumerStatefulWidget {
  const DataScreen({super.key});
  @override
  ConsumerState<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends ConsumerState<DataScreen> {
  bool _busy = false;

  Future<void> _run(Future<String> Function() job) async {
    setState(() => _busy = true);
    String msg;
    try {
      msg = await job();
    } on FormatException catch (e) {
      msg = e.message;
    } catch (e) {
      msg = tvcFriendlyError(e, action: 'finish that');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    _say(context, msg);
  }

  Future<String> _exportAll() async {
    final repo = ref.read(repositoryProvider);
    final items = ref.read(historyProvider).value ?? const <ActivitySummary>[];
    if (items.isEmpty) return 'There is nothing to export yet.';
    final tracks = [for (final a in items) await _track(repo, a)];
    await ref.read(dataIoProvider).shareGpx('openpace-all.gpx', toGpx(tracks));
    return '';
  }

  Future<String> _import() async {
    final repo = ref.read(repositoryProvider);
    final files = await ref.read(dataIoProvider).pickGpx();
    if (files.isEmpty) return '';
    var added = 0, skipped = 0;
    for (final text in files) {
      for (final t in parseGpx(text)) {
        if (await repo.importTrack(t) == null) {
          skipped++;
        } else {
          added++;
        }
      }
    }
    if (added == 0) return 'Already on this phone: $skipped ${skipped == 1 ? 'activity' : 'activities'}.';
    return 'Added $added ${added == 1 ? 'activity' : 'activities'}${skipped > 0 ? ', skipped $skipped already here' : ''}.';
  }

  @override
  Widget build(BuildContext context) {
    final u = ref.watch(unitsProvider);
    ref.watch(historyProvider); // keeps the list loaded for Export
    final k = context.tvc;
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(k.gutter, k.md, k.gutter, k.xl),
        children: [
          Text('Distance units', style: text.titleLarge),
          SizedBox(height: k.sm),
          SegmentedButton<Units>(
            segments: const [
              ButtonSegment(value: Units.km, label: Text('Kilometres')),
              ButtonSegment(value: Units.mi, label: Text('Miles')),
            ],
            selected: {u},
            onSelectionChanged: (s) =>
                ref.read(unitsProvider.notifier).set(s.first),
          ),
          SizedBox(height: k.xl),
          Text('Shoes', style: text.titleLarge),
          SizedBox(height: k.xs),
          Text('Count the distance on each pair and see when to replace them.', style: muted),
          SizedBox(height: k.md),
          TvcButton(
            label: 'Your shoes',
            icon: Icons.directions_run,
            kind: TvcButtonKind.tonal,
            expand: true,
            onPressed: () => Navigator.pushNamed(context, '/shoes'),
          ),
          SizedBox(height: k.xl),
          Text('Your data', style: text.titleLarge),
          SizedBox(height: k.xs),
          Text(
            'Your activities stay on this phone. Take them with you as GPX files any other app can read.',
            style: muted,
          ),
          SizedBox(height: k.md),
          TvcButton(
            label: 'Export all activities',
            icon: Icons.ios_share,
            expand: true,
            onPressed: _busy ? null : () => _run(_exportAll),
          ),
          SizedBox(height: k.sm),
          TvcButton(
            label: 'Import GPX files',
            icon: Icons.file_open_outlined,
            kind: TvcButtonKind.tonal,
            expand: true,
            onPressed: _busy ? null : () => _run(_import),
          ),
          SizedBox(height: k.sm),
          Text(
            'To share one activity, open it and tap the share icon.',
            style: muted,
          ),
        ],
      ),
    );
  }
}
