import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/tokens.dart';
import '../ui/tvc_pill_button.dart';

/// Asks for a permission the right way: on first open, after one sentence of why. The sheet shows
/// once per [key]; "Allow" runs [onAllow] (the app's real OS request), "Not now" never nags again.
abstract final class TvcPermissionPrimer {
  /// Returns true if the sheet was shown (first open), false if it was shown before.
  static Future<bool> askOnFirstOpen(
    BuildContext context, {
    required String key,
    required IconData icon,
    required String title,
    required String reason,
    required Future<void> Function() onAllow,
    String allowLabel = 'Allow',
    String laterLabel = 'Not now',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final flag = 'tvc_permission_asked_$key';
    if (prefs.getBool(flag) ?? false) return false;
    await prefs.setBool(flag, true);
    if (!context.mounted) return false;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final k = ctx.tvc;
        final s = Theme.of(ctx).colorScheme;
        final t = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(k.gutter, k.sm, k.gutter, k.xl),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 32, color: s.primary),
              SizedBox(height: k.lg),
              Semantics(header: true, child: Text(title, style: t.headlineSmall)),
              SizedBox(height: k.sm),
              Text(reason, style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant)),
              SizedBox(height: k.xl),
              TvcPillButton(
                label: allowLabel,
                onPressed: () async {
                  Navigator.pop(ctx);
                  await onAllow();
                },
              ),
              SizedBox(height: k.sm),
              Align(
                alignment: Alignment.center,
                child: TextButton(onPressed: () => Navigator.pop(ctx), child: Text(laterLabel)),
              ),
            ]),
          ),
        );
      },
    );
    return true;
  }
}
