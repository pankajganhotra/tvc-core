import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import 'ledger/food.dart';
import 'ledger/money.dart';
import 'ledger/states.dart';
import 'palettes.dart';
import 'specs/specs.dart';

void main() => runApp(const GalleryApp());

/// Demo gallery of the tvc_core mobile standard: every core widget in light/dark with any app
/// palette, plus the 390 dp redesign screen of each app.
class GalleryApp extends StatefulWidget {
  const GalleryApp({super.key});

  @override
  State<GalleryApp> createState() => _GalleryAppState();
}

class _GalleryAppState extends State<GalleryApp> {
  AppPalettes palettes = AppPalettes.plateWise;
  ThemeMode mode = ThemeMode.system;
  TvcDirection? direction;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'tvc_core gallery',
      debugShowCheckedModeBanner: false,
      theme: direction?.theme(Brightness.light) ?? tvcTheme(palettes.light),
      darkTheme: direction?.theme(Brightness.dark) ?? tvcTheme(palettes.dark),
      themeMode: mode,
      home: GalleryHome(
        palettes: palettes,
        mode: mode,
        direction: direction,
        onDirection: (d) => setState(() => direction = d),
        onPalettes: (p) => setState(() => palettes = p),
        onMode: (m) => setState(() => mode = m),
      ),
    );
  }
}

class GalleryHome extends StatelessWidget {
  const GalleryHome({
    super.key,
    required this.palettes,
    required this.mode,
    required this.direction,
    required this.onDirection,
    required this.onPalettes,
    required this.onMode,
  });

  final AppPalettes palettes;
  final ThemeMode mode;
  final TvcDirection? direction;
  final ValueChanged<TvcDirection?> onDirection;
  final ValueChanged<AppPalettes> onPalettes;
  final ValueChanged<ThemeMode> onMode;

  @override
  Widget build(BuildContext context) {
    return TvcAppShell(
      destinations: const [
        TvcDestination(icon: Icons.widgets_outlined, selectedIcon: Icons.widgets, label: 'Widgets'),
        TvcDestination(icon: Icons.layers_outlined, selectedIcon: Icons.layers, label: 'States'),
        TvcDestination(icon: Icons.phone_android_outlined, selectedIcon: Icons.phone_android, label: 'Apps'),
        TvcDestination(icon: Icons.auto_stories_outlined, selectedIcon: Icons.auto_stories, label: 'Looks'),
        TvcDestination(icon: Icons.tune, label: 'Theme'),
      ],
      tabs: [
        const _WidgetsTab(),
        const _StatesTab(),
        const _AppsTab(),
        _LooksTab(direction: direction, onDirection: onDirection),
        _ThemeTab(palettes: palettes, mode: mode, onPalettes: onPalettes, onMode: onMode),
      ],
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: EdgeInsets.only(bottom: context.tvc.xxl),
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(context.tvc.gutter, context.tvc.lg, context.tvc.gutter, context.tvc.sm),
          child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.headlineMedium)),
        ),
        ...children,
      ],
    ),
  );
}

class _WidgetsTab extends StatelessWidget {
  const _WidgetsTab();

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final pad = EdgeInsets.symmetric(horizontal: k.gutter);
    return _Page(
      title: 'Widgets',
      children: [
        Padding(
          padding: pad,
          child: Column(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TvcButton(label: 'Primary', expand: true, onPressed: () {}),
              TvcButton(label: 'Tonal', kind: TvcButtonKind.tonal, expand: true, onPressed: () {}),
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: TvcButton(label: 'Outline', kind: TvcButtonKind.outline, onPressed: () {}),
                  ),
                  Expanded(
                    child: TvcButton(label: 'Saving', loading: true, onPressed: () {}),
                  ),
                ],
              ),
              TvcButton(label: 'Delete', kind: TvcButtonKind.destructive, onPressed: () {}),
            ],
          ),
        ),
        TvcRowGroup(
          title: 'List rows (swipe the first)',
          children: [
            TvcListRow(
              key: const ValueKey('swipe'),
              leading: const CircleAvatar(child: Icon(Icons.receipt_long_outlined)),
              title: 'Dinner at Toit',
              subtitle: 'Riya paid ₹3,600',
              trailing: const Text('₹900'),
              onTap: () {},
              swipeActions: [
                TvcRowAction(label: 'Edit', icon: Icons.edit_outlined, onPressed: () {}),
                TvcRowAction(label: 'Delete', icon: Icons.delete_outline, destructive: true, onPressed: () {}),
              ],
            ),
            TvcListRow(
              title: 'Vibration',
              subtitle: 'Haptic feedback on taps',
              trailing: Switch(value: TvcHaptics.enabled, onChanged: (_) {}),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(k.gutter, k.xl, k.gutter, 0),
          child: Column(
            spacing: 20,
            children: const [
              TvcTextField(
                label: 'Amount',
                hint: '0',
                prefix: Icon(Icons.currency_rupee),
                keyboardType: TextInputType.number,
              ),
              TvcTextField(label: 'Note', hint: 'What was it for?', helper: 'Everyone in the group sees this.'),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(k.gutter, k.xl, k.gutter, 0),
          child: Column(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TvcButton(
                label: 'Open a 2-step sheet',
                kind: TvcButtonKind.outline,
                onPressed: () => TvcPagedSheet.show(
                  context,
                  pages: [
                    const TvcSheetPage(
                      title: 'How much?',
                      primaryLabel: 'Next',
                      child: TvcTextField(label: 'Amount', hint: '0'),
                    ),
                    const TvcSheetPage(
                      title: 'Split with',
                      primaryLabel: 'Save',
                      child: Text('Choose people on this page.'),
                    ),
                  ],
                ),
              ),
              TvcButton(
                label: 'Open the paywall',
                kind: TvcButtonKind.outline,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (c) => Scaffold(
                      body: SafeArea(
                        child: TvcPaywall(
                          title: 'Go Plus',
                          benefits: const ['Unlimited history', 'Export to CSV', 'No ads'],
                          plans: const [
                            TvcPlan(
                              id: 'y',
                              title: 'Yearly',
                              price: '₹999',
                              perMonth: '₹83 a month',
                              badge: 'Best value',
                            ),
                            TvcPlan(id: 'm', title: 'Monthly', price: '₹149'),
                          ],
                          onSubscribe: (_) {},
                          onRestore: () {},
                          onClose: () => Navigator.of(c).pop(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatesTab extends StatefulWidget {
  const _StatesTab();
  @override
  State<_StatesTab> createState() => _StatesTabState();
}

class _StatesTabState extends State<_StatesTab> {
  bool loading = true;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    return _Page(
      title: 'States',
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: k.gutter),
          child: const TvcHeroNumber(
            caption: 'Hero number',
            value: '₹4,180',
            delta: '+₹900 since Monday',
            deltaPositive: true,
          ),
        ),
        TvcListRow(
          title: 'Loading',
          trailing: Switch(value: loading, onChanged: (v) => setState(() => loading = v)),
        ),
        TvcSkeleton(
          loading: loading,
          child: TvcRowGroup(
            children: [
              for (final n in ['Goa trip', 'Flat 302', 'Sunday cricket'])
                TvcListRow(
                  leading: const CircleAvatar(child: Icon(Icons.group_outlined)),
                  title: n,
                  subtitle: 'Balance updated today',
                ),
            ],
          ),
        ),
        SizedBox(
          height: 360,
          child: TvcEmptyState(
            illustration: Icon(Icons.receipt_long_outlined, size: 64, color: Theme.of(context).colorScheme.primary),
            title: 'No expenses yet',
            body: 'Add the first one and we will keep the maths.',
            ctaLabel: 'Add expense',
            onCta: () {},
          ),
        ),
        SizedBox(
          height: 300,
          child: TvcErrorState(
            body: 'We could not reach the server. Your changes are saved on this phone.',
            onRetry: () {},
          ),
        ),
      ],
    );
  }
}

class _AppsTab extends StatelessWidget {
  const _AppsTab();
  @override
  Widget build(BuildContext context) => _Page(
    title: 'App specs',
    children: [
      for (final spec in AppSpec.all)
        TvcListRow(
          leading: CircleAvatar(backgroundColor: spec.palettes.light.primary, radius: 12),
          title: spec.palettes.name,
          subtitle: '390 dp redesign screen',
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Theme(
                data: tvcTheme(spec.darkFirst ? spec.palettes.dark : spec.palettes.light),
                child: Builder(builder: spec.builder),
              ),
            ),
          ),
        ),
    ],
  );
}

class _ThemeTab extends StatelessWidget {
  const _ThemeTab({required this.palettes, required this.mode, required this.onPalettes, required this.onMode});
  final AppPalettes palettes;
  final ThemeMode mode;
  final ValueChanged<AppPalettes> onPalettes;
  final ValueChanged<ThemeMode> onMode;

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    return _Page(
      title: 'Theme',
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: k.gutter, vertical: k.sm),
          child: SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
            ],
            selected: {mode},
            onSelectionChanged: (s) {
              TvcHaptics.play(TvcHaptic.selection);
              onMode(s.first);
            },
          ),
        ),
        TvcRowGroup(
          title: 'Palette',
          children: [
            for (final p in AppPalettes.all)
              TvcListRow(
                leading: CircleAvatar(backgroundColor: p.light.primary, radius: 12),
                title: p.name,
                trailing: p == palettes
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary, semanticLabel: 'selected')
                    : null,
                onTap: () => onPalettes(p),
              ),
          ],
        ),
      ],
    );
  }
}

/// Whole-app looks (TVC-268). Pick one and every screen below, and the rest of the gallery, wears it.
class _LooksTab extends StatelessWidget {
  const _LooksTab({required this.direction, required this.onDirection});
  final TvcDirection? direction;
  final ValueChanged<TvcDirection?> onDirection;

  void _open(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final on = direction != null;
    final t = Theme.of(context).textTheme;
    return _Page(
      title: 'Looks',
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: context.tvc.gutter),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
            Text('Ledger & Larder: warm editorial for money, budgeting, food and recipes.', style: t.bodyLarge),
            TvcButton(
              label: on ? 'Back to the default look' : 'Wear Ledger & Larder',
              kind: on ? TvcButtonKind.outline : TvcButtonKind.primary,
              expand: true,
              onPressed: () => onDirection(on ? null : LedgerLarder.direction),
            ),
          ]),
        ),
        if (on) ...[
          TvcRowGroup(title: 'Money and budgeting', children: [
            TvcListRow(title: 'Budget home', onTap: () => _open(context, const MoneyHome())),
            TvcListRow(title: 'Category detail', onTap: () => _open(context, BudgetDetail(category: categories[2]))),
            TvcListRow(title: 'Split a trip', onTap: () => _open(context, const SplitUp())),
            TvcListRow(title: 'Error state', onTap: () => _open(context, const LedgerError())),
          ]),
          TvcRowGroup(title: 'Food and recipes', children: [
            TvcListRow(title: 'Food home', onTap: () => _open(context, const FoodHome())),
            TvcListRow(title: 'Recipe detail', onTap: () => _open(context, const RecipeDetail())),
            TvcListRow(title: 'Meal plan', onTap: () => _open(context, const MealPlan())),
            TvcListRow(title: 'Empty state', onTap: () => _open(context, const LedgerEmpty())),
          ]),
        ],
      ],
    );
  }
}
