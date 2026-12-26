import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../domain/geo.dart';
import '../domain/series.dart';
import 'providers.dart';

/// Tracks that begin within [within] metres of each other, biggest group first.
List<List<List<SeriesPoint>>> areasOf(List<List<SeriesPoint>> tracks, {double within = 25000}) {
  final out = <List<List<SeriesPoint>>>[];
  for (final t in tracks) {
    if (t.length < 2) continue;
    final g = out.where((g) => haversineMeters(g.first.first.lat, g.first.first.lng, t.first.lat, t.first.lng) <= within).firstOrNull;
    g == null ? out.add([t]) : g.add(t);
  }
  return out..sort((a, b) => b.length.compareTo(a.length));
}

final _allTracks = FutureProvider.autoDispose<List<List<SeriesPoint>>>((ref) async {
  final items = await ref.watch(historyProvider.future);
  return [for (final a in items) await ref.watch(thumbProvider(a.id).future)];
});

/// Every route on one sheet, area by area. The ways taken often grow strong, the rest stay faint.
class RoutesScreen extends ConsumerWidget {
  const RoutesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('All your routes')),
      body: ref.watch(_allTracks).when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => TvcErrorState(body: tvcFriendlyError(e, action: 'draw your routes'), onRetry: () => ref.invalidate(_allTracks)),
        data: (tracks) {
          final areas = areasOf(tracks);
          if (areas.isEmpty) {
            return const TvcEmptyState(illustration: Icon(Icons.route_outlined, size: 56), title: 'No routes yet', body: 'Record an activity and its route is drawn here.');
          }
          return ListView(
            padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.xl),
            children: [
              Text('The more often you take a way, the stronger its line. Pinch to look closer.', style: text.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
              SizedBox(height: k.md),
              for (final a in areas) ...[
                Semantics(
                  label: '${a.length} ${a.length == 1 ? 'route' : 'routes'} in one area',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: ColoredBox(
                      color: s.surfaceContainerLow,
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: InteractiveViewer(maxScale: 8, child: CustomPaint(size: Size.infinite, painter: _All(a, s.primary))),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: k.xs, bottom: k.xl),
                  child: Text('${a.length} ${a.length == 1 ? 'route' : 'routes'}', style: text.titleSmall),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _All extends CustomPainter {
  _All(this.tracks, this.line);
  final List<List<SeriesPoint>> tracks;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final all = tracks.expand((t) => t);
    final minLat = all.map((p) => p.lat).reduce(math.min), maxLat = all.map((p) => p.lat).reduce(math.max);
    final minLng = all.map((p) => p.lng).reduce(math.min), maxLng = all.map((p) => p.lng).reduce(math.max);
    final k = math.cos((minLat + maxLat) / 2 * math.pi / 180);
    final w = math.max((maxLng - minLng) * k, 1e-7), h = math.max(maxLat - minLat, 1e-7);
    const pad = 24.0;
    final scale = math.min((size.width - 2 * pad) / w, (size.height - 2 * pad) / h);
    final ox = (size.width - w * scale) / 2, oy = (size.height - h * scale) / 2;
    final paint = Paint()
      ..color = line.withValues(alpha: (1.6 / math.sqrt(tracks.length)).clamp(0.22, 0.9))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final t in tracks) {
      final path = Path();
      for (final (i, p) in t.indexed) {
        final x = ox + (p.lng - minLng) * k * scale, y = oy + (maxLat - p.lat) * scale;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_All old) => old.tracks != tracks || old.line != line;
}
