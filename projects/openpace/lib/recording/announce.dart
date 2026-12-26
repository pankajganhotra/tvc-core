import 'package:flutter_tts/flutter_tts.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// What to say when [meters] has passed a new whole kilometre since [lastKm], or null.
/// Example: "5 kilometres. Time 28:10. Pace 5 minutes 38 per kilometre."
String? kmAnnouncement({
  required double meters,
  required int lastKm,
  required int seconds,
  required bool ride,
}) {
  final km = (meters / 1000).floor();
  if (km <= lastKm || km < 1) return null;
  final unit = km == 1 ? 'kilometre' : 'kilometres';
  final t = _spokenTime(seconds);
  if (ride) {
    final avg = seconds == 0 ? 0.0 : meters / seconds * 3.6;
    return '$km $unit. Time $t. Average ${avg.toStringAsFixed(1)} kilometres per hour.';
  }
  final p = seconds == 0 ? 0 : (seconds / (meters / 1000)).round();
  return '$km $unit. Time $t. Pace ${p ~/ 60} minutes ${p % 60} per kilometre.';
}

String _spokenTime(int s) {
  final h = s ~/ 3600, m = (s % 3600) ~/ 60;
  return h > 0 ? '$h hours $m minutes' : '$m minutes ${s % 60} seconds';
}

/// Speaks kilometre updates. Replaceable in tests.
abstract class Announcer {
  Future<void> speak(String text);
  Future<void> stop();
}

class TtsAnnouncer implements Announcer {
  final FlutterTts _tts = FlutterTts();

  @override
  Future<void> speak(String text) async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.speak(text);
    } catch (_) {
      // No speech engine on this phone: the screen still shows everything.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

/// Keeps the screen on during a recording. Replaceable in tests.
abstract class ScreenAwake {
  Future<void> set(bool on);
}

class WakelockAwake implements ScreenAwake {
  @override
  Future<void> set(bool on) async {
    try {
      await (on ? WakelockPlus.enable() : WakelockPlus.disable());
    } catch (_) {}
  }
}
