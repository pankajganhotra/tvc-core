import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../domain/series.dart';
import 'providers.dart';

/// Asked once, because this is the only thing in the app that uses the internet.
final streetMapProvider = NotifierProvider<BoolPref, bool>(() => BoolPref('street_map', false));

Future<void> openStreetMap(BuildContext context, WidgetRef ref, List<SeriesPoint> series) async {
  if (!ref.read(streetMapProvider)) {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Load the street map?'),
        content: const Text(
          'The map comes from OpenFreeMap over the internet. They can see your internet address and which area you look at. Your route, times and name stay on this phone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Load map')),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    ref.read(streetMapProvider.notifier).set(true);
  }
  await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => MapScreen(series: series)));
}

/// One route on a real street map.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.series});
  final List<SeriesPoint> series;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  MapLibreMapController? _map;
  bool _ready = false, _late = false, _drawn = false;
  int _try = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _wait() => _timer = Timer(const Duration(seconds: 15), () {
    if (mounted && !_drawn) setState(() => _late = true);
  });

  LatLngBounds get _bounds {
    final lat = [for (final p in widget.series) p.lat], lng = [for (final p in widget.series) p.lng];
    return LatLngBounds(
      southwest: LatLng(lat.reduce(math.min), lng.reduce(math.min)),
      northeast: LatLng(lat.reduce(math.max), lng.reduce(math.max)),
    );
  }

  String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  Future<void> _draw(ColorScheme s) async {
    final m = _map!;
    final way = [for (final p in widget.series) LatLng(p.lat, p.lng)];
    await m.addLine(LineOptions(geometry: way, lineColor: _hex(s.surface), lineWidth: 9, lineJoin: 'round'));
    await m.addLine(LineOptions(geometry: way, lineColor: _hex(s.primary), lineWidth: 5, lineJoin: 'round'));
    for (final (at, c) in [(way.first, s.onSurface), (way.last, s.secondary)]) {
      await m.addCircle(CircleOptions(geometry: at, circleRadius: 7, circleColor: _hex(c), circleStrokeColor: _hex(s.surface), circleStrokeWidth: 3));
    }
    await m.moveCamera(CameraUpdate.newLatLngBounds(_bounds, left: 48, top: 48, right: 48, bottom: 48));
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mid = _bounds;
    return Scaffold(
      appBar: AppBar(title: const Text('Street map')),
      body: _late && !_ready
          ? TvcErrorState(
              body: 'The map did not load. Check your internet connection.',
              onRetry: () => setState(() {
                _late = false;
                _try++;
                _wait();
              }),
            )
          : Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      MapLibreMap(
                        key: ValueKey(_try),
                        styleString: 'https://tiles.openfreemap.org/styles/${dark ? 'dark' : 'liberty'}',
                        initialCameraPosition: CameraPosition(
                          target: LatLng((mid.southwest.latitude + mid.northeast.latitude) / 2, (mid.southwest.longitude + mid.northeast.longitude) / 2),
                          zoom: 13,
                        ),
                        attributionEnabled: false, // written out below, always in sight
                        tiltGesturesEnabled: false,
                        minMaxZoomPreference: const MinMaxZoomPreference(null, 18),
                        foregroundLoadColor: s.surfaceContainerLow, // no black flash before the first picture
                        onMapCreated: (c) => _map = c,
                        onStyleLoadedCallback: () => _draw(s),
                        onMapIdle: () {
                          if (_ready && !_drawn && mounted) setState(() => _drawn = true);
                        },
                      ),
                      // Covers the black of a map that has nothing to show yet; a slow connection gets to see it fill in.
                      if (!_drawn && !_late) Positioned.fill(child: ColoredBox(color: s.surfaceContainerLow)),
                      if (!_drawn) const Positioned(left: 0, right: 0, top: 0, child: LinearProgressIndicator(semanticsLabel: 'Loading the street map')),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      'OpenFreeMap © OpenMapTiles, data from OpenStreetMap',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: s.onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
