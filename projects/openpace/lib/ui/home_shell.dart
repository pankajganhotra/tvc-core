import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../domain/format.dart';
import '../recording/recorder.dart';
import 'history_screen.dart';
import 'progress_screen.dart';
import 'providers.dart';

/// Log and Progress at the bottom with Record in the middle. A strip above the bar leads
/// back to a recording that is running or was cut short.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recording = ref.watch(recorderProvider.select((r) => r.state != RecorderState.idle));
    final cut = !recording && ref.watch(unfinishedProvider).value != null;
    void record() => Navigator.pushNamed(context, '/record');

    return TvcAppShell(
      destinations: const [
        TvcDestination(icon: Icons.view_agenda_outlined, selectedIcon: Icons.view_agenda, label: 'Log'),
        TvcDestination(icon: Icons.emoji_events_outlined, selectedIcon: Icons.emoji_events, label: 'Progress'),
      ],
      tabs: const [HistoryScreen(), ProgressScreen()],
      centre: TvcCentreAction(icon: Icons.play_arrow_rounded, tooltip: recording ? 'Back to your recording' : 'Record', onPressed: record),
      miniBar: recording || cut ? _Strip(recording: recording, onTap: record) : null,
    );
  }
}

class _Strip extends ConsumerWidget {
  const _Strip({required this.recording, required this.onTap});
  final bool recording;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(unitsProvider);
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final live = recording ? ref.watch(recorderProvider).live : null;
    return Material(
      color: s.primaryContainer,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          // Room for the raised button, which stands 12 above the bar.
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Row(
            children: [
              Icon(recording ? Icons.fiber_manual_record : Icons.history, size: 20, color: s.onPrimaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  live == null ? 'A recording was cut short' : '${formatDistance(live.distanceMeters)} in ${formatDuration(live.elapsedSeconds)}',
                  style: text.titleMedium?.copyWith(color: s.onPrimaryContainer),
                ),
              ),
              Text(recording ? 'Open' : 'Go on', style: text.labelLarge?.copyWith(color: s.onPrimaryContainer)),
            ],
          ),
        ),
      ),
    );
  }
}
