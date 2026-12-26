import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../data/activity_repository.dart';
import '../domain/format.dart';
import '../domain/stats.dart';
import 'history_screen.dart' show formatDate, sportIcon, sportLabel;

const _names = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December', //
];

/// One month of training. The more distance a day has, the stronger its colour; a tap opens it.
class TrainingCalendar extends StatefulWidget {
  const TrainingCalendar({super.key, required this.items, required this.now});
  final List<ActivitySummary> items;
  final DateTime now;

  @override
  State<TrainingCalendar> createState() => _TrainingCalendarState();
}

class _TrainingCalendarState extends State<TrainingCalendar> {
  late DateTime _month = DateTime(widget.now.year, widget.now.month);

  void _move(int by) => setState(() => _month = DateTime(_month.year, _month.month + by));

  Future<void> _open(List<ActivitySummary> day) async {
    if (day.length == 1) {
      await Navigator.pushNamed(context, '/activity/${day.first.id}');
      return;
    }
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final a in day)
              ListTile(
                leading: Icon(sportIcon(a.sport)),
                title: Text(a.title.isEmpty ? sportLabel(a.sport) : a.title),
                subtitle: Text('${formatDistance(a.distanceMeters)} in ${formatDuration(a.movingSeconds)}'),
                onTap: () => Navigator.pop(ctx, a.id),
              ),
          ],
        ),
      ),
    );
    if (id != null && mounted) await Navigator.pushNamed(context, '/activity/$id');
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final days = monthDays(widget.items, _month.year, _month.month);
    double of(List<ActivitySummary>? l) => (l ?? const []).fold(0, (t, a) => t + a.distanceMeters);
    final top = days.values.fold<double>(0, (t, l) => of(l) > t ? of(l) : t);
    final total = days.values.fold<double>(0, (t, l) => t + of(l));
    final n = DateTime(_month.year, _month.month + 1, 0).day;
    final blank = _month.weekday - 1;
    final last = _month.year == widget.now.year && _month.month == widget.now.month;
    final first = widget.items.isEmpty
        ? widget.now
        : widget.items.map((a) => a.startedAt.toLocal()).reduce((a, b) => a.isBefore(b) ? a : b);
    Widget cell(int d) {
      final l = days[d], share = top == 0 ? 0.0 : of(l) / top;
      final today = last && d == widget.now.day;
      final bg = l == null ? Colors.transparent : Color.lerp(s.primaryContainer, s.primary, share)!;
      // The text colour that reads better on this shade.
      final fg = l == null ? s.onSurface : (share > 0.5 ? s.onPrimary : s.onPrimaryContainer);
      final face = Center(
        child: Container(
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
            border: today ? Border.all(color: s.primary, width: 2) : null,
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: Text(
              '$d',
              style: text.labelLarge?.copyWith(color: fg, fontWeight: l == null ? FontWeight.w400 : FontWeight.w700),
            ),
          ),
        ),
      );
      if (l == null) return ExcludeSemantics(child: face);
      return Semantics(
        button: true,
        label: '${formatDate(l.first.startedAt)}, ${formatDistance(of(l))}',
        excludeSemantics: true,
        child: InkResponse(onTap: () => _open(l), radius: 26, child: face),
      );
    }

    return TvcCard(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Month before',
                onPressed: DateTime(first.year, first.month).isBefore(_month) ? () => _move(-1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text('${_names[_month.month - 1]} ${_month.year}', style: text.titleMedium, textAlign: TextAlign.center),
                    Text(
                      days.isEmpty ? 'Nothing recorded' : '${formatDistance(total)} on ${days.length} ${days.length == 1 ? 'day' : 'days'}',
                      style: text.bodyMedium?.copyWith(color: s.onSurfaceVariant),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              IconButton(tooltip: 'Month after', onPressed: last ? null : () => _move(1), icon: const Icon(Icons.chevron_right)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final d in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(d, textAlign: TextAlign.center, style: text.labelMedium?.copyWith(color: s.onSurfaceVariant)),
                  ),
                ),
            ],
          ),
          for (var w = 0; w < ((blank + n) / 7).ceil(); w++)
            SizedBox(
              height: 46,
              child: Row(
                children: [
                  for (var i = 0; i < 7; i++)
                    Expanded(
                      child: switch (w * 7 + i - blank + 1) { final d when d >= 1 && d <= n => cell(d), _ => const SizedBox.shrink() },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
