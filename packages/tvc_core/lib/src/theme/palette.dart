import 'package:material_ui/material_ui.dart';

/// The colour roles of the TVC design system for **one brightness**. Apps may define their own
/// (Lifafa: `lifafaLight`); the ready constants are the PlateWise "Fresh Plate" values.
@immutable
class TvcPalette {
  const TvcPalette({
    required this.brightness,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.surface,
    required this.surfaceContainerLow,
    required this.surfaceContainerHigh,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.error,
    required this.onError,
    required this.positive,
    required this.info,
    Color? webBackdrop,
  }) : webBackdrop = webBackdrop ?? (brightness == Brightness.dark ? const Color(0xFF050607) : const Color(0xFF0B0D12));

  final Brightness brightness;
  final Color primary, onPrimary, primaryContainer, onPrimaryContainer;

  /// Accent. Also the "over target" colour: error red is only for real errors.
  final Color secondary, onSecondary, secondaryContainer, onSecondaryContainer;

  /// Canvas.
  final Color surface;

  /// Cards.
  final Color surfaceContainerLow;

  /// Sheets, inputs, chips that are off.
  final Color surfaceContainerHigh;
  final Color onSurface, onSurfaceVariant, outline, outlineVariant;
  final Color error, onError;

  /// Semantic colours (also exposed by `TvcTokens`).
  final Color positive, info;

  /// Colour behind the centred column of `WebFrame` on wide screens. Dark in both modes so the
  /// column reads as a frame; defaults to #0B0D12 (light) / #050607 (dark). Apps may override.
  final Color webBackdrop;

  static const freshLight = TvcPalette(
    brightness: Brightness.light,
    primary: Color(0xFF1F6B4A),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFD7F0E2),
    onPrimaryContainer: Color(0xFF0A2E1D),
    // Spec says #B85C1E, which is 4.31:1 on the canvas (needs 4.5 for "X kcal over" text); darkened.
    secondary: Color(0xFFB35619),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFFFE6D3),
    onSecondaryContainer: Color(0xFF4A230A),
    surface: Color(0xFFFAF8F3),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainerHigh: Color(0xFFF0EDE5),
    onSurface: Color(0xFF171A18),
    onSurfaceVariant: Color(0xFF59615C),
    outline: Color(0xFFC9CFCA),
    outlineVariant: Color(0xFFE3E6E1),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    positive: Color(0xFF1F6B4A),
    info: Color(0xFF2563A8),
  );

  static const freshDark = TvcPalette(
    brightness: Brightness.dark,
    primary: Color(0xFF6FD3A3),
    onPrimary: Color(0xFF00391F),
    primaryContainer: Color(0xFF124D33),
    onPrimaryContainer: Color(0xFFD7F0E2),
    secondary: Color(0xFFFFB784),
    onSecondary: Color(0xFF3A1B05),
    secondaryContainer: Color(0xFF5A2E0F),
    onSecondaryContainer: Color(0xFFFFE6D3),
    surface: Color(0xFF101412),
    surfaceContainerLow: Color(0xFF181D1A),
    surfaceContainerHigh: Color(0xFF222925),
    onSurface: Color(0xFFE7EBE8),
    onSurfaceVariant: Color(0xFFA9B3AD),
    outline: Color(0xFF3B4540),
    outlineVariant: Color(0xFF2A322E),
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    positive: Color(0xFF6FD3A3),
    info: Color(0xFF8DB8F0),
  );

  ColorScheme get colorScheme => ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: onPrimary,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimaryContainer,
        secondary: secondary,
        onSecondary: onSecondary,
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: onSecondaryContainer,
        error: error,
        onError: onError,
        surface: surface,
        onSurface: onSurface,
        surfaceContainerLowest: surfaceContainerLow,
        surfaceContainerLow: surfaceContainerLow,
        surfaceContainer: surfaceContainerHigh,
        surfaceContainerHigh: surfaceContainerHigh,
        surfaceContainerHighest: surfaceContainerHigh,
        onSurfaceVariant: onSurfaceVariant,
        outline: outline,
        outlineVariant: outlineVariant,
        surfaceTint: Colors.transparent,
      );
}
