import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Phone-only sizes of the TVC mobile standard (TVC-78). Everything is in logical pixels
/// (dp on Android, pt on iOS). Spacing, radii and colours live in `TvcTokens`.
abstract final class TvcMobile {
  /// Smallest touch target (Material 48 dp, Apple 44 pt; we use the larger).
  static const double minTarget = 48;

  /// Primary (thumb) button height. Secondary/compact buttons use [buttonHeightCompact].
  static const double buttonHeight = 56;
  static const double buttonHeightCompact = 48;

  /// Bottom navigation bar height, without the system inset.
  static const double navBarHeight = 80;

  /// List row minimum heights: one line, two lines.
  static const double rowHeight = 56;
  static const double rowHeightTwoLine = 72;

  /// Avatar/leading slot of a list row.
  static const double rowLeading = 40;

  /// The design width every spec and golden is drawn at.
  static const double designWidth = 390;

  /// Content never gets wider than this on tablets/foldables; it centres instead.
  static const double maxContentWidth = 600;
}

/// Motion of the mobile standard. Durations follow Material 3 / HIG ranges; curves are the M3
/// emphasized pair. Read `tvcReduceMotion(context)` and pass [Duration.zero] when it is true.
abstract final class TvcMotion {
  /// Finger down: scale to [pressScale] in [press].
  static const press = Duration(milliseconds: 100);
  static const double pressScale = 0.97;

  /// Small state changes: toggles, colour, icon swaps.
  static const micro = Duration(milliseconds: 150);

  /// Most transitions: expand/collapse, tab fade-through, list insert.
  static const standard = Duration(milliseconds: 250);

  /// Entering pages and sheets.
  static const enter = Duration(milliseconds: 350);

  /// Leaving pages and sheets (exits are faster than entrances).
  static const exit = Duration(milliseconds: 200);

  /// One-off celebrations (goal reached, payment done). Never on a loop.
  static const celebrate = Duration(milliseconds: 600);

  /// Elements entering the screen decelerate; leaving ones accelerate.
  static const Curve enterCurve = Cubic(0.05, 0.7, 0.1, 1.0); // M3 emphasized decelerate
  static const Curve exitCurve = Cubic(0.3, 0.0, 0.8, 0.15); // M3 emphasized accelerate
  static const Curve standardCurve = Cubic(0.2, 0.0, 0, 1.0); // M3 standard

  /// Settle with a little overshoot (checkbox tick, added-to-cart badge).
  static const Curve settle = Cubic(0.34, 1.4, 0.64, 1);

  /// List items entering one after another are delayed by this much each (max 6 items).
  static const stagger = Duration(milliseconds: 40);

  /// [d], or zero when the OS asks for reduced motion.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;

  /// Page transitions: material_ui's defaults are already the standard (predictive back on
  /// Android, the native slide on iOS). Never replace them with a custom `PageRouteBuilder`
  /// fade for whole pages; use `TvcOpen` (container transform) for card → detail.
  static const pageTransitions = PageTransitionsTheme();
}

/// What happened, not how strong the buzz is. Widgets call [TvcHaptics.play] with a meaning; the
/// mapping to the platform is in one place.
enum TvcHaptic {
  /// Tab change, toggle, stepper tick, picker detent.
  selection,

  /// Primary button press.
  light,

  /// A commit: saved, added, swipe action crossed its threshold.
  medium,

  /// Confirming something destructive.
  heavy,

  /// Goal reached, payment done, settled up.
  success,

  /// Validation error, action refused.
  warning,
}

/// Haptic feedback with one switch. Apps expose [enabled] in Settings ("Vibration").
abstract final class TvcHaptics {
  static bool enabled = true;

  static Future<void> play(TvcHaptic h) async {
    if (!enabled) return;
    switch (h) {
      case TvcHaptic.selection:
        await HapticFeedback.selectionClick();
      case TvcHaptic.light:
        await HapticFeedback.lightImpact();
      case TvcHaptic.medium:
        await HapticFeedback.mediumImpact();
      case TvcHaptic.heavy:
        await HapticFeedback.heavyImpact();
      case TvcHaptic.success:
        // Two light taps read as "done" on both platforms.
        await HapticFeedback.lightImpact();
        await Future<void>.delayed(const Duration(milliseconds: 90));
        await HapticFeedback.mediumImpact();
      case TvcHaptic.warning:
        await HapticFeedback.heavyImpact();
        await Future<void>.delayed(const Duration(milliseconds: 70));
        await HapticFeedback.heavyImpact();
    }
  }
}
