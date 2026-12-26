import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Direction 1, "Ledger & Larder" (warm editorial): bottle green and beetroot on warm paper,
/// Fraunces over Inter, page-tab corners. For money, budgeting, expense split, food, recipes
/// and meal plans. Spec: TVC-269 task document `directions`, section 1 (TVC-268).
abstract final class LedgerLarder {
  static const light = TvcPalette(
    brightness: Brightness.light,
    primary: Color(0xFF1F4A3A),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDCEBDF),
    onPrimaryContainer: Color(0xFF0E2A1F),
    secondary: Color(0xFF7A2E4D),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFF3DCE5),
    onSecondaryContainer: Color(0xFF3D0F22),
    surface: Color(0xFFF8F5EF),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainerHigh: Color(0xFFEFEAE1),
    onSurface: Color(0xFF1C1B18),
    onSurfaceVariant: Color(0xFF5A564E),
    outline: Color(0xFF8A847A),
    outlineVariant: Color(0xFFD9D3C8),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    positive: Color(0xFF2E6B2F),
    info: Color(0xFF2B5A8A),
    webBackdrop: Color(0xFF14130F),
  );

  static const dark = TvcPalette(
    brightness: Brightness.dark,
    primary: Color(0xFF9FD3B8),
    onPrimary: Color(0xFF08281B),
    primaryContainer: Color(0xFF1F4A3A),
    onPrimaryContainer: Color(0xFFCDEBDA),
    secondary: Color(0xFFF0A9C4),
    onSecondary: Color(0xFF4A1330),
    secondaryContainer: Color(0xFF5E2340),
    onSecondaryContainer: Color(0xFFFBD9E6),
    surface: Color(0xFF151412),
    surfaceContainerLow: Color(0xFF1E1C19),
    surfaceContainerHigh: Color(0xFF2A2723),
    onSurface: Color(0xFFEDE8DF),
    onSurfaceVariant: Color(0xFFBDB6AA),
    outline: Color(0xFF8E877C),
    outlineVariant: Color(0xFF3E3A34),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    positive: Color(0xFF93D69A),
    info: Color(0xFFA6C8F0),
    webBackdrop: Color(0xFF0A0908),
  );

  static const displayFamily = 'Fraunces';

  /// Fraunces at [size]: opsz 144 by default (the "ink settled" cut), SOFT 50, WONK 0.
  static TextStyle fraunces(TextStyle base, {double opsz = 144, double wght = 600}) => base.copyWith(
        fontFamily: displayFamily,
        package: 'tvc_core',
        fontVariations: [FontVariation('opsz', opsz), FontVariation('wght', wght), const FontVariation('SOFT', 50), const FontVariation('WONK', 0)],
      );

  // The spec lists a 14 px label; the library floor is 16 px (owner readable-type rule), so labels are 16.
  static TextTheme _text(TextTheme t) => t.copyWith(
        displayLarge: fraunces(t.displayLarge!.copyWith(fontSize: 40, height: 44 / 40, fontWeight: FontWeight.w600, letterSpacing: 0)),
        displayMedium: fraunces(t.displayMedium!.copyWith(fontSize: 40, height: 44 / 40, fontWeight: FontWeight.w600, letterSpacing: 0)),
        displaySmall: fraunces(t.displaySmall!.copyWith(fontSize: 32, height: 38 / 32, fontWeight: FontWeight.w600), opsz: 96),
        headlineLarge: fraunces(t.headlineLarge!.copyWith(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w500), opsz: 72, wght: 500),
        headlineMedium: fraunces(t.headlineMedium!.copyWith(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w500), opsz: 72, wght: 500),
        headlineSmall: fraunces(t.headlineSmall!.copyWith(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w500), opsz: 36, wght: 500),
        titleLarge: fraunces(t.titleLarge!.copyWith(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w500), opsz: 36, wght: 500),
        titleMedium: t.titleMedium!.copyWith(fontSize: 18, height: 24 / 18, fontWeight: FontWeight.w600),
        titleSmall: t.titleSmall!.copyWith(fontSize: 18, height: 24 / 18, fontWeight: FontWeight.w600),
      );

  static TvcTokens _tokens(TvcTokens t, Brightness b) => t.copyWith(
        // Paper on paper: level 1 is a tone plus a 1 px border, never a drop shadow.
        cardShadow: const [],
        sheetShadow: b == Brightness.dark ? const [] : const [BoxShadow(color: Color(0x0F000000), offset: Offset(0, -2), blurRadius: 16)],
      );

  static const direction = TvcDirection(
    id: 'ledger-larder',
    name: 'Ledger & Larder',
    light: light,
    dark: dark,
    displayFamily: displayFamily,
    radii: TvcRadii(sm: 8, md: 14, lg: 22, xl: 28),
    shape: TvcShape.folio,
    signature: TvcSignatureMotion.inkSettle,
    adjustText: _text,
    adjustTokens: _tokens,
  );
}
