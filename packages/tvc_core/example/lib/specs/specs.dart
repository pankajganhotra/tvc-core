// The "after" screen of each app's redesign spec (TVC-78), drawn at 390 dp with tvc_core 0.5.0
// widgets only. Data is illustrative mock-up content for the spec, not live data.
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import '../palettes.dart';

class AppSpec {
  const AppSpec(this.slug, this.palettes, this.builder, {this.darkFirst = false});

  final String slug;
  final AppPalettes palettes;
  final WidgetBuilder builder;

  /// The app's default theme is dark (games, Settle Up).
  final bool darkFirst;

  static final all = [
    AppSpec('settle-up', AppPalettes.settleUp, (_) => const SettleUpHome(), darkFirst: true),
    AppSpec('platewise', AppPalettes.plateWise, (_) => const PlateWiseToday()),
    AppSpec('lifafa', AppPalettes.lifafa, (_) => const LifafaWishlist()),
    AppSpec('kafila-run', AppPalettes.kafilaRun, (_) => const KafilaMenu(), darkFirst: true),
    AppSpec('brickblocker', AppPalettes.brickBlocker, (_) => const BrickMenu(), darkFirst: true),
    AppSpec('openpace', AppPalettes.openPace, (_) => const OpenPaceHome()),
    AppSpec('kyc-track', AppPalettes.kycTrack, (_) => const KycClients()),
  ];
}

// Shared bits ---------------------------------------------------------------------------------

class _Avatar extends StatelessWidget {
  const _Avatar(this.text, {this.icon});
  final String text;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: 20,
      backgroundColor: s.primaryContainer,
      foregroundColor: s.onPrimaryContainer,
      child: icon != null ? Icon(icon, size: 20) : Text(text, style: Theme.of(context).textTheme.labelLarge),
    );
  }
}

/// Amount with a sign and a semantic colour: never colour alone.
class _Money extends StatelessWidget {
  const _Money(this.label, this.amount, {required this.owed});
  final String label, amount;
  final bool owed;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final c = owed ? context.tvc.positive : s.secondary;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: text.labelMedium?.copyWith(color: c)),
        Text(amount, style: text.titleMedium?.copyWith(color: c)),
      ],
    );
  }
}

/// Three round quick actions in a row; from about 150% text they become full-width rows so the
/// labels never break mid-word ("Add expens / e").
class _QuickActions extends StatelessWidget {
  const _QuickActions(this.actions);
  final List<(IconData, String)> actions;
  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    if (MediaQuery.textScalerOf(context).scale(16) >= 24) {
      return TvcRowGroup(
        children: [
          for (final (icon, label) in actions)
            TvcListRow(
              leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
              title: label,
              onTap: () {},
            ),
        ],
      );
    }
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: k.lg),
      child: Row(children: [for (final (icon, label) in actions) _QuickAction(icon, label)]),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Expanded(
      child: TvcPressable(
        onTap: () {},
        haptic: TvcHaptic.light,
        child: Semantics(
          button: true,
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(color: s.surfaceContainerHigh, shape: BoxShape.circle),
                child: Icon(icon, color: s.primary),
              ),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ),
      ),
    );
  }
}

// 1. Settle Up --------------------------------------------------------------------------------

class SettleUpHome extends StatelessWidget {
  const SettleUpHome({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    return TvcAppShell(
      destinations: const [
        TvcDestination(icon: Icons.home_outlined, selectedIcon: Icons.home, label: 'Home'),
        TvcDestination(icon: Icons.group_outlined, selectedIcon: Icons.group, label: 'Groups'),
        TvcDestination(icon: Icons.person_outline, selectedIcon: Icons.person, label: 'Friends'),
        TvcDestination(icon: Icons.receipt_long_outlined, selectedIcon: Icons.receipt_long, label: 'Activity'),
      ],
      centre: TvcCentreAction(icon: Icons.add, tooltip: 'Add expense', onPressed: () {}),
      tabs: [
        SafeArea(
          child: ListView(
            padding: EdgeInsets.only(bottom: k.xxl),
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(k.gutter, k.xl, k.gutter, k.xl),
                child: const TvcHeroNumber(
                  caption: 'Overall, you are owed',
                  value: '₹4,180',
                  delta: '+₹900 since Monday',
                  deltaPositive: true,
                ),
              ),
              const _QuickActions([
                (Icons.add, 'Add expense'),
                (Icons.handshake_outlined, 'Settle up'),
                (Icons.group_add_outlined, 'New group'),
              ]),
              SizedBox(height: k.lg),
              TvcRowGroup(
                title: 'Groups',
                children: [
                  TvcListRow(
                    leading: const _Avatar('', icon: Icons.beach_access_outlined),
                    title: 'Goa trip',
                    subtitle: '4 people · 2 new',
                    trailing: const _Money('you are owed', '₹2,340', owed: true),
                    onTap: () {},
                  ),
                  TvcListRow(
                    leading: const _Avatar('', icon: Icons.home_outlined),
                    title: 'Flat 302',
                    subtitle: 'Rent due Monday',
                    trailing: const _Money('you owe', '₹1,050', owed: false),
                    onTap: () {},
                  ),
                  TvcListRow(
                    leading: const _Avatar('', icon: Icons.sports_cricket_outlined),
                    title: 'Sunday cricket',
                    subtitle: 'All settled',
                    trailing: Icon(Icons.check_circle_outline, color: context.tvc.positive, semanticLabel: 'settled'),
                    onTap: () {},
                  ),
                ],
              ),
              TvcRowGroup(
                title: 'Friends',
                children: [
                  TvcListRow(
                    leading: const _Avatar('RS'),
                    title: 'Riya Sharma',
                    trailing: const _Money('owes you', '₹2,890', owed: true),
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(),
        const SizedBox(),
        const SizedBox(),
      ],
    );
  }
}

// 2. PlateWise --------------------------------------------------------------------------------

class PlateWiseToday extends StatelessWidget {
  const PlateWiseToday({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final text = Theme.of(context).textTheme;
    return TvcAppShell(
      destinations: const [
        TvcDestination(icon: Icons.today_outlined, selectedIcon: Icons.today, label: 'Today'),
        TvcDestination(icon: Icons.insights_outlined, selectedIcon: Icons.insights, label: 'Progress'),
      ],
      centre: TvcCentreAction(icon: Icons.photo_camera, tooltip: 'Log a meal', onPressed: () {}),
      tabs: [
        SafeArea(
          child: ListView(
            padding: EdgeInsets.only(bottom: k.xxl),
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(k.gutter, k.lg, k.gutter, 0),
                child: Text(
                  'Thursday, 18 Dec',
                  style: text.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
              SizedBox(height: k.lg),
              const Center(
                child: TvcProgressRing(
                  value: 1420,
                  target: 1896,
                  label: 'left today',
                  unit: 'kcal',
                  size: 200,
                  stroke: 14,
                ),
              ),
              SizedBox(height: k.xl),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: k.gutter),
                child: const TvcStatRow(
                  tiles: [
                    TvcStatTile(label: 'Protein', value: '42', unit: 'g'),
                    TvcStatTile(label: 'Carbs', value: '118', unit: 'g'),
                    TvcStatTile(label: 'Fat', value: '21', unit: 'g'),
                  ],
                ),
              ),
              SizedBox(height: k.sm),
              TvcRowGroup(
                title: 'Meals',
                children: [
                  TvcListRow(
                    leading: const _Avatar('', icon: Icons.free_breakfast_outlined),
                    title: 'Poha with peanuts',
                    subtitle: 'Breakfast · 8:40',
                    trailing: Text('310 kcal', style: text.titleMedium),
                    onTap: () {},
                  ),
                  TvcListRow(
                    leading: const _Avatar('', icon: Icons.lunch_dining_outlined),
                    title: 'Dal, rice, bhindi',
                    subtitle: 'Lunch · 13:15',
                    trailing: Text('166 kcal', style: text.titleMedium),
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(),
      ],
    );
  }
}

// 3. Shagun Lifafa ----------------------------------------------------------------------------

class LifafaWishlist extends StatelessWidget {
  const LifafaWishlist({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    Widget goal(String title, String raised, String target, double f, IconData icon) => Padding(
      padding: EdgeInsets.only(bottom: k.md),
      child: TvcCard(
        onTap: () {},
        child: Row(
          children: [
            _Avatar('', icon: icon),
            SizedBox(width: k.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  SizedBox(height: k.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(k.radiusPill),
                    child: LinearProgressIndicator(value: f, minHeight: 8, backgroundColor: s.surfaceContainerHigh),
                  ),
                  SizedBox(height: k.sm),
                  Text('$raised of $target', style: text.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        backgroundColor: s.surface,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back), onPressed: () {}),
        title: Text('Aanya & Kabir', style: text.titleLarge),
        actions: [IconButton(tooltip: 'Edit event', icon: const Icon(Icons.edit_outlined), onPressed: () {})],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.xxl),
        children: [
          const TvcHeroNumber(caption: 'Shagun received', value: '₹38,500', delta: '23 guests · 12 Feb wedding'),
          SizedBox(height: k.xl),
          const TvcSectionHeader(title: 'Wishlist'),
          SizedBox(height: k.md),
          goal('Honeymoon in Kerala', '₹21,000', '₹60,000', .35, Icons.flight_takeoff),
          goal('New sofa', '₹14,500', '₹35,000', .41, Icons.weekend_outlined),
          goal('Pressure cooker set', '₹3,000', '₹4,500', .67, Icons.soup_kitchen_outlined),
        ],
      ),
      bottomNavigationBar: TvcBottomActionBar(
        secondary: TvcButton(
          label: 'Add a goal',
          kind: TvcButtonKind.ghost,
          compact: true,
          icon: Icons.add,
          onPressed: () {},
        ),
        action: TvcButton(label: 'Share wishlist', icon: Icons.ios_share, expand: true, onPressed: () {}),
      ),
    );
  }
}

// 4. Kafila Run (game menu) -------------------------------------------------------------------

class KafilaMenu extends StatelessWidget {
  const KafilaMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [s.primaryContainer, s.surface],
            stops: const [0, .55],
          ),
        ),
        child: SafeArea(
          child: TvcFillScroll(
            padding: EdgeInsets.symmetric(horizontal: k.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Spacer(),
                    IconButton(tooltip: 'Leaderboard', icon: const Icon(Icons.leaderboard_outlined), onPressed: () {}),
                    IconButton(tooltip: 'Settings', icon: const Icon(Icons.settings_outlined), onPressed: () {}),
                  ],
                ),
                SizedBox(height: k.xl),
                Text('Kafila Run', textAlign: TextAlign.center, style: text.displayMedium),
                SizedBox(height: k.sm),
                Text(
                  'Swipe to switch lanes. Keep the march going.',
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(color: s.onSurfaceVariant),
                ),
                const Spacer(),
                const TvcHeroNumber(caption: 'Best run', value: '2,418', unit: 'm', center: true),
                SizedBox(height: k.xl),
                TvcRowGroup(
                  children: [
                    TvcListRow(
                      leading: Icon(Icons.flag_outlined, color: s.primary),
                      title: 'Run 1,000 m without a hit',
                      trailing: Text('640/1,000', style: text.labelLarge),
                    ),
                    TvcListRow(
                      leading: Icon(Icons.local_fire_department_outlined, color: s.primary),
                      title: 'Collect 50 flags',
                      trailing: Icon(Icons.check_circle, color: context.tvc.positive, semanticLabel: 'done'),
                    ),
                  ],
                ),
                SizedBox(height: k.xl),
                TvcButton(label: 'Play', icon: Icons.play_arrow_rounded, expand: true, onPressed: () {}),
                SizedBox(height: k.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// 5. Brick Blocker (game menu) ----------------------------------------------------------------

class BrickMenu extends StatelessWidget {
  const BrickMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    Widget level(int n, {bool locked = false, int stars = 0}) => TvcPressable(
      onTap: locked ? null : () {},
      haptic: TvcHaptic.selection,
      child: Semantics(
        button: !locked,
        label: locked ? 'Level $n, locked' : 'Level $n, $stars of 3 stars',
        excludeSemantics: true,
        child: Container(
          decoration: BoxDecoration(
            color: locked ? s.surfaceContainerLow : s.surfaceContainerHigh,
            borderRadius: k.borderMd,
            border: Border.all(color: n == 4 ? s.primary : s.outlineVariant, width: n == 4 ? 2 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              locked ? Icon(Icons.lock_outline, color: s.onSurfaceVariant) : Text('$n', style: text.headlineMedium),
              SizedBox(height: k.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    Icon(
                      i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 16,
                      color: i < stars ? s.secondary : s.onSurfaceVariant,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: TvcFillScroll(
          padding: EdgeInsets.symmetric(horizontal: k.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Brick Blocker', style: text.headlineMedium)),
                  IconButton(tooltip: 'Sound on', icon: const Icon(Icons.volume_up_outlined), onPressed: () {}),
                ],
              ),
              SizedBox(height: k.lg),
              const TvcHeroNumber(caption: 'High score', value: '18,240'),
              SizedBox(height: k.xl),
              const TvcSectionHeader(title: 'Levels'),
              SizedBox(height: k.md),
              for (final r in const [
                [(1, false, 3), (2, false, 3), (3, false, 2)],
                [(4, false, 1), (5, true, 0), (6, true, 0)],
              ]) ...[
                Row(
                  spacing: 12,
                  children: [
                    for (final (n, locked, stars) in r)
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: level(n, locked: locked, stars: stars),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              const Spacer(),
              TvcButton(label: 'Continue level 4', icon: Icons.play_arrow_rounded, expand: true, onPressed: () {}),
              SizedBox(height: k.lg),
            ],
          ),
        ),
      ),
    );
  }
}

// 6. OpenPace ---------------------------------------------------------------------------------

class OpenPaceHome extends StatelessWidget {
  const OpenPaceHome({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    const km = [5.2, 0.0, 8.1, 3.4, 0.0, 6.7, 0.0];
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final week = Semantics(
      label: 'Distance per day this week: ${[for (var i = 0; i < 7; i++) '${days[i]} ${km[i]} km'].join(', ')}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < 7; i++)
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 80,
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: km[i] == 0 ? 4 : 80 * km[i] / 8.1,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: km[i] == 0 ? s.outlineVariant : s.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  SizedBox(height: k.sm),
                  Text(days[i], style: text.labelMedium?.copyWith(color: s.onSurfaceVariant)),
                ],
              ),
            ),
        ],
      ),
    );
    return TvcAppShell(
      destinations: const [
        TvcDestination(icon: Icons.home_outlined, selectedIcon: Icons.home, label: 'Home'),
        TvcDestination(icon: Icons.person_outline, selectedIcon: Icons.person, label: 'You'),
      ],
      centre: TvcCentreAction(icon: Icons.play_arrow_rounded, tooltip: 'Start a run', onPressed: () {}),
      tabs: [
        SafeArea(
          child: ListView(
            padding: EdgeInsets.only(bottom: k.xxl),
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(k.gutter, k.xl, k.gutter, k.lg),
                child: const TvcHeroNumber(
                  caption: 'This week',
                  value: '23.4',
                  unit: 'km',
                  delta: '+4.1 km on last week',
                  deltaPositive: true,
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: k.md),
                child: week,
              ),
              SizedBox(height: k.sm),
              TvcRowGroup(
                title: 'Recent',
                children: [
                  TvcListRow(
                    leading: const _Avatar('', icon: Icons.directions_run),
                    title: 'Morning run',
                    subtitle: 'Sat · 6.7 km · 5:42 /km',
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {},
                  ),
                  TvcListRow(
                    leading: const _Avatar('', icon: Icons.directions_run),
                    title: 'Easy run',
                    subtitle: 'Thu · 3.4 km · 6:10 /km',
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(),
      ],
    );
  }
}

// 7. KYC Track --------------------------------------------------------------------------------

enum _Kyc { verified, pending, expiring, rejected }

class KycClients extends StatelessWidget {
  const KycClients({super.key});

  @override
  Widget build(BuildContext context) {
    final k = context.tvc;
    final s = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    Widget status(_Kyc st) {
      final (String label, IconData icon, Color fg, Color bg) = switch (st) {
        _Kyc.verified => ('Verified', Icons.verified_outlined, s.onPrimaryContainer, s.primaryContainer),
        _Kyc.pending => ('Pending', Icons.schedule, s.onSurface, s.surfaceContainerHigh),
        _Kyc.expiring => ('Expiring', Icons.warning_amber_rounded, s.onSecondaryContainer, s.secondaryContainer),
        _Kyc.rejected => ('Rejected', Icons.error_outline, s.onError, s.error),
      };
      // Bounded so the Flexible label below can wrap even when the row hands the trailing
      // widget unbounded width (normal text size, chip beside the title).
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: DecoratedBox(
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(k.radiusPill)),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: k.sm + 2, vertical: k.xs),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: fg),
                SizedBox(width: k.xs),
                // Flexible: at 200% text a long status ("Expires in 9 days") wraps inside the chip.
                Flexible(
                  child: Text(label, style: text.labelMedium?.copyWith(color: fg)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget client(String name, String docs, _Kyc st) => TvcListRow(
      leading: _Avatar(name.split(' ').map((w) => w[0]).take(2).join()),
      title: name,
      subtitle: docs,
      trailing: status(st),
      onTap: () {},
      swipeActions: [TvcRowAction(label: 'Remind', icon: Icons.notifications_outlined, onPressed: () {})],
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.only(bottom: 96),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(k.gutter, k.lg, k.gutter, 0),
              child: Text('Clients', style: text.headlineMedium),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(k.gutter, k.lg, k.gutter, k.sm),
              child: const TvcStatRow(
                tiles: [
                  TvcStatTile(label: 'Pending', value: '12'),
                  TvcStatTile(label: 'Expiring', value: '3'),
                  TvcStatTile(label: 'Verified', value: '41'),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: k.gutter, vertical: k.sm),
              child: SearchBar(
                hintText: 'Search name or PAN',
                leading: const Icon(Icons.search),
                elevation: const WidgetStatePropertyAll(0),
                backgroundColor: WidgetStatePropertyAll(s.surfaceContainerHigh),
                constraints: const BoxConstraints(minHeight: 52),
              ),
            ),
            TvcRowGroup(
              title: 'Needs action',
              children: [
                client('Meera Iyer', 'PAN, Aadhaar · uploaded today', _Kyc.pending),
                client('Rohan Gupta', 'Passport · renew by 27 Dec', _Kyc.expiring),
                client('Farhan Ali', 'Address proof unreadable', _Kyc.rejected),
              ],
            ),
            TvcRowGroup(title: 'Done', children: [client('Sneha Rao', 'All 3 documents', _Kyc.verified)]),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Add client'),
      ),
    );
  }
}
