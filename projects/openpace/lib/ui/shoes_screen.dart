import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../data/activity_repository.dart';
import '../data/db.dart' show Shoe;
import '../domain/format.dart';
import 'providers.dart';

double shoeMeters(List<ActivitySummary> items, String id) =>
    items.where((a) => a.shoeId == id).fold(0, (t, a) => t + a.distanceMeters);

/// How far each pair has gone, and which one new activities get.
class ShoesScreen extends ConsumerWidget {
  const ShoesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(unitsProvider);
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final items = ref.watch(historyProvider).value ?? const [];
    void add() => showModalBottomSheet<void>(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => const _AddShoe());
    return Scaffold(
      appBar: AppBar(title: const Text('Shoes')),
      body: ref.watch(shoesProvider).when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => TvcErrorState(body: tvcFriendlyError(e, action: 'load your shoes'), onRetry: () => ref.invalidate(shoesProvider)),
        data: (shoes) => shoes.isEmpty
            ? TvcEmptyState(
                illustration: Icon(Icons.directions_run, size: 64, color: s.primary),
                title: 'Know when to replace them',
                body: 'Add your shoes and OpenPace counts the distance they have done.',
                ctaLabel: 'Add shoes',
                onCta: add,
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.xl),
                children: [
                  for (final x in shoes) Padding(padding: EdgeInsets.only(bottom: k.sm), child: _Pair(x, shoeMeters(items, x.id))),
                  SizedBox(height: k.sm),
                  TvcButton(label: 'Add shoes', icon: Icons.add, kind: TvcButtonKind.tonal, expand: true, onPressed: add),
                  SizedBox(height: k.md),
                  Text('New runs, walks and hikes get the pair in use. Change it for one activity under Edit.', style: text.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
                ],
              ),
      ),
    );
  }
}

class _Pair extends ConsumerWidget {
  const _Pair(this.shoe, this.metres);
  final Shoe shoe;
  final double metres;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${shoe.name}?'),
        content: const Text('Your activities stay. They no longer say which shoes you wore.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes == true) await ref.read(repositoryProvider).deleteShoe(shoe.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final worn = metres >= shoe.limitMeters;
    final repo = ref.read(repositoryProvider);
    return TvcCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(shoe.name, style: text.titleMedium)),
              IconButton(tooltip: 'Delete ${shoe.name}', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(context, ref)),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: (metres / shoe.limitMeters).clamp(0, 1).toDouble(),
              color: worn ? s.error : s.primary,
              backgroundColor: s.surfaceContainerHigh,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            worn ? '${formatDistance(metres)}. Time for a new pair.' : '${formatDistance(metres)} of ${formatDistance(shoe.limitMeters)}',
            style: text.bodyMedium?.copyWith(color: worn ? s.error : s.onSurfaceVariant),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('In use'),
            value: shoe.inUse,
            onChanged: (v) => repo.wearShoe(v ? shoe.id : null),
          ),
        ],
      ),
    );
  }
}

class _AddShoe extends ConsumerStatefulWidget {
  const _AddShoe();
  @override
  ConsumerState<_AddShoe> createState() => _AddShoeState();
}

class _AddShoeState extends ConsumerState<_AddShoe> {
  final _name = TextEditingController();
  late final _limit = TextEditingController(text: toUnit(700000).round().toString());
  String? _badName, _badLimit;

  @override
  void dispose() {
    _name.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim(), n = double.tryParse(_limit.text.trim());
    setState(() {
      _badName = name.isEmpty ? 'Give them a name, like the brand and colour' : null;
      _badLimit = n == null || n < 1 || n > 10000 ? 'Enter a distance between 1 and 10000 $unitName' : null;
    });
    if (_badName != null || _badLimit != null) return;
    final nav = Navigator.of(context);
    if (await TvcFeedback.run(context, () => ref.read(repositoryProvider).addShoe(name, n! * unitMeters), success: 'Shoes added', action: 'add your shoes')) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(k.gutter, 0, k.gutter, MediaQuery.viewInsetsOf(context).bottom + k.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add shoes', style: Theme.of(context).textTheme.titleLarge),
          SizedBox(height: k.lg),
          TvcTextField(label: 'Name', controller: _name, errorText: _badName, textInputAction: TextInputAction.next),
          SizedBox(height: k.lg),
          TvcTextField(
            label: 'Replace after ($unitName)',
            controller: _limit,
            errorText: _badLimit,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          SizedBox(height: k.xl),
          TvcButton(label: 'Save shoes', expand: true, onPressed: _save),
        ],
      ),
    );
  }
}
