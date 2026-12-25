import 'package:material_ui/material_ui.dart';

const _tabular = [FontFeature.tabularFigures()];
const _fallback = ['Roboto'];

/// Type scale of the TVC design system (15 slots, none under 16px: owner readable-type rule). Fonts are bundled in this package
/// (Plus Jakarta Sans for display/headings, Inter for body/labels; both OFL).
abstract final class TvcTypography {
  static const _package = 'tvc_core';
  static const displayFamilyDefault = 'PlusJakartaSans';
  static const bodyFamily = 'Inter';

  /// [displayFamily] replaces the display face for the display/headline/titleLarge slots
  /// (Lifafa passes its own serif, bundled in the app).
  static TextTheme textTheme({String? displayFamily, String? displayPackage, String? bodyFamily, String? bodyPackage}) {
    TextStyle display(double size, double line, FontWeight w, {double? spacing}) => TextStyle(
          fontFamily: displayFamily ?? displayFamilyDefault,
          package: displayFamily == null ? _package : displayPackage,
          fontFamilyFallback: _fallback,
          fontSize: size,
          height: line / size,
          fontWeight: w,
          letterSpacing: spacing,
          fontFeatures: _tabular,
        );
    TextStyle body(double size, double line, FontWeight w) => TextStyle(
          fontFamily: bodyFamily ?? TvcTypography.bodyFamily,
          package: bodyFamily == null ? _package : bodyPackage,
          fontFamilyFallback: _fallback,
          fontSize: size,
          height: line / size,
          fontWeight: w,
          fontFeatures: _tabular,
        );
    return TextTheme(
      displayLarge: display(48, 52, FontWeight.w800, spacing: -0.48),
      displayMedium: display(36, 40, FontWeight.w700),
      displaySmall: display(32, 38, FontWeight.w700),
      headlineLarge: display(30, 36, FontWeight.w700),
      headlineMedium: display(28, 34, FontWeight.w700),
      headlineSmall: display(24, 30, FontWeight.w700),
      titleLarge: display(22, 28, FontWeight.w700),
      titleMedium: body(16, 24, FontWeight.w600),
      titleSmall: body(16, 24, FontWeight.w600),
      bodyLarge: body(16, 24, FontWeight.w400),
      bodyMedium: body(16, 24, FontWeight.w400),
      labelLarge: body(16, 24, FontWeight.w600),
      labelMedium: body(16, 24, FontWeight.w500),
      bodySmall: body(16, 24, FontWeight.w400),
      labelSmall: body(16, 24, FontWeight.w500),
    );
  }
}
