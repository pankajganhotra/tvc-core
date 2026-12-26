import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../domain/format.dart';
import '../domain/matched.dart';
import '../domain/series.dart';
import '../domain/track_point.dart';
import 'history_screen.dart' show formatDate, sportLabel;
import 'palette.dart';
import 'providers.dart';
import 'route_view.dart';

/// Makes a picture of one activity, 1080 x 1350, to post or send anywhere.
class ShareScreen extends ConsumerStatefulWidget {
  const ShareScreen({super.key, required this.detail});
  final ActivityDetail detail;

  @override
  ConsumerState<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends ConsumerState<ShareScreen> {
  final _picture = GlobalKey();
  int _look = 0;
  bool _hide = true, _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    await TvcFeedback.run(context, () async {
      final box = _picture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 1080 / box.size.width);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await ref.read(dataIoProvider).sharePicture('openpace.png', png!.buffer.asUint8List());
    }, success: 'Picture ready', action: 'make the picture');
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final text = Theme.of(context).textTheme;
    final series = _hide ? hideEnds(widget.detail.series) : widget.detail.series;
    return Scaffold(
      appBar: AppBar(title: const Text('Share a picture')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.lg),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: RepaintBoundary(key: _picture, child: SharePicture(detail: widget.detail, series: series, look: _look)),
                ),
              ),
            ),
            SizedBox(height: k.lg),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                for (final (i, n) in ['Magenta', 'Night', 'Paper'].indexed)
                  ChoiceChip(label: Text(n), selected: _look == i, onSelected: (_) => setState(() => _look = i)),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hide where I start and finish'),
              subtitle: Text('Leaves out the first and last ${units == Units.km ? '200 m' : '650 ft'}', style: text.bodyMedium),
              value: _hide,
              onChanged: (v) => setState(() => _hide = v),
            ),
            SizedBox(height: k.md),
            TvcButton(label: 'Share picture', icon: Icons.ios_share, expand: true, loading: _busy, onPressed: _share),
          ],
        ),
      ),
    );
  }
}

/// The picture itself. Always 4:5, with text that ignores the phone's text size so it fits.
class SharePicture extends StatelessWidget {
  const SharePicture({super.key, required this.detail, required this.series, required this.look});
  final ActivityDetail detail;
  final List<SeriesPoint> series;
  final int look;

  @override
  Widget build(BuildContext context) {
    final (bg, ink, line) = switch (look) {
      0 => (openPaceLight.primary, openPaceLight.onPrimary, openPaceLight.secondaryContainer),
      1 => (openPaceDark.surface, openPaceDark.onSurface, openPaceDark.primary),
      _ => (openPaceLight.surface, openPaceLight.onSurface, openPaceLight.primary),
    };
    final a = detail.summary, ride = a.sport == Sport.ride;
    final text = Theme.of(context).textTheme;
    Widget fact(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.labelMedium?.copyWith(color: ink)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: text.titleLarge?.copyWith(color: ink, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    return MediaQuery.withNoTextScaling(
      child: ColoredBox(
        color: bg,
        child: AspectRatio(
          aspectRatio: 4 / 5,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.title.isEmpty ? sportLabel(a.sport) : a.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge?.copyWith(color: ink, fontWeight: FontWeight.w800),
                ),
                Text(formatDate(a.startedAt), style: text.bodyMedium?.copyWith(color: ink)),
                Expanded(child: CustomPaint(size: Size.infinite, painter: _Line(series, line))),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    fact('Distance', formatDistance(a.distanceMeters)),
                    const SizedBox(width: 10),
                    fact('Time', formatDuration(a.movingSeconds)),
                    const SizedBox(width: 10),
                    fact(ride ? 'Speed' : 'Pace', ride ? formatSpeed(a.avgSpeedMps) : formatPace(a.avgSpeedMps)),
                  ],
                ),
                const SizedBox(height: 14),
                Text('OpenPace', style: text.labelLarge?.copyWith(color: ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends CustomPainter {
  _Line(this.series, this.color);
  final List<SeriesPoint> series;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = RoutePainter.project(series, size, 18);
    if (pts.length < 2) return;
    canvas.drawPath(
      Path()..addPolygon(pts, false),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Line old) => old.series != series || old.color != color;
}
