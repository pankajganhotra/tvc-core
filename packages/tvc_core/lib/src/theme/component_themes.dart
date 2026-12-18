import 'package:material_ui/material_ui.dart';
import 'package:wolt_modal_sheet/wolt_modal_sheet.dart';

import 'palette.dart';
import 'tokens.dart';

/// Component themes derived from the palette and tokens. `FilledButton.tonal` has no own theme
/// slot: use `TvcPillButton(tonal: true)` for the primaryContainer look.
abstract final class TvcComponentThemes {
  static const _pill = StadiumBorder();

  static ButtonStyle _button(TextTheme text, {required Color bg, required Color fg, BorderSide? side}) => ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(64, 56)),
        shape: const WidgetStatePropertyAll(_pill),
        textStyle: WidgetStatePropertyAll(text.labelLarge),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 24)),
        backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? bg.withValues(alpha: 0.38) : bg),
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? fg.withValues(alpha: 0.38) : fg),
        side: side == null ? null : WidgetStatePropertyAll(side),
      );

  static FilledButtonThemeData filledButton(TvcPalette p, TextTheme t) =>
      FilledButtonThemeData(style: _button(t, bg: p.primary, fg: p.onPrimary));

  static OutlinedButtonThemeData outlinedButton(TvcPalette p, TextTheme t) => OutlinedButtonThemeData(
      style: _button(t, bg: Colors.transparent, fg: p.primary, side: BorderSide(color: p.outline)));

  static TextButtonThemeData textButton(TvcPalette p, TextTheme t) => TextButtonThemeData(
      style: _button(t, bg: Colors.transparent, fg: p.primary).copyWith(
        minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
      ));

  static ChipThemeData chip(TvcPalette p, TvcTokens k, TextTheme t) => ChipThemeData(
        backgroundColor: p.surfaceContainerHigh,
        selectedColor: p.primaryContainer,
        checkmarkColor: p.onPrimaryContainer,
        labelStyle: t.labelLarge?.copyWith(color: p.onSurface),
        secondaryLabelStyle: t.labelLarge?.copyWith(color: p.onPrimaryContainer),
        side: BorderSide.none,
        shape: _pill,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      );

  static InputDecorationThemeData input(TvcPalette p, TvcTokens k, TextTheme t) {
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
        borderRadius: k.borderSm, borderSide: w == 0 ? BorderSide.none : BorderSide(color: c, width: w));
    return InputDecorationThemeData(
      filled: true,
      fillColor: p.surfaceContainerHigh,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      border: border(p.primary, 0),
      enabledBorder: border(p.primary, 0),
      focusedBorder: border(p.primary, 2),
      errorBorder: border(p.error, 2),
      focusedErrorBorder: border(p.error, 2),
      contentPadding: EdgeInsets.symmetric(horizontal: k.lg, vertical: k.md),
      labelStyle: t.labelMedium?.copyWith(color: p.onSurfaceVariant),
      hintStyle: t.bodyLarge?.copyWith(color: p.onSurfaceVariant),
    );
  }

  static BottomSheetThemeData bottomSheet(TvcPalette p, TvcTokens k) => BottomSheetThemeData(
        backgroundColor: p.surfaceContainerHigh,
        modalBarrierColor: const Color(0x66000000),
        showDragHandle: true,
        dragHandleSize: const Size(36, 4),
        dragHandleColor: p.outline,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(k.radiusXl))),
        constraints: const BoxConstraints(maxWidth: 640),
      );

  static CardThemeData card(TvcPalette p, TvcTokens k) => CardThemeData(
        color: p.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: k.borderLg, side: BorderSide(color: p.outlineVariant)),
      );

  static NavigationBarThemeData navigationBar(TvcPalette p, TextTheme t) => NavigationBarThemeData(
        height: 80,
        backgroundColor: p.surfaceContainerLow,
        indicatorColor: p.primaryContainer,
        indicatorShape: _pill,
        surfaceTintColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((s) =>
            IconThemeData(color: s.contains(WidgetState.selected) ? p.onPrimaryContainer : p.onSurfaceVariant)),
        labelTextStyle: WidgetStateProperty.resolveWith((s) => t.labelMedium?.copyWith(
            color: s.contains(WidgetState.selected) ? p.primary : p.onSurfaceVariant)),
      );

  static DialogThemeData dialog(TvcPalette p, TvcTokens k, TextTheme t) => DialogThemeData(
        backgroundColor: p.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: k.borderLg),
        titleTextStyle: t.titleLarge?.copyWith(color: p.onSurface),
        contentTextStyle: t.bodyMedium?.copyWith(color: p.onSurfaceVariant),
      );

  static SnackBarThemeData snackBar(TvcPalette p, TvcTokens k, TextTheme t) => SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.onSurface,
        contentTextStyle: t.bodyMedium?.copyWith(color: p.surface),
        actionTextColor: p.brightness == Brightness.light ? p.primaryContainer : p.primary,
        shape: RoundedRectangleBorder(borderRadius: k.borderMd),
      );

  static WoltModalSheetThemeData woltSheet(TvcPalette p, TvcTokens k) => WoltModalSheetThemeData(
        backgroundColor: p.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: const Color(0x66000000),
        showDragHandle: true,
        dragHandleColor: p.outline,
        dragHandleSize: const Size(36, 4),
        topBarShadowColor: Colors.transparent,
        sabGradientColor: p.surfaceContainerHigh,
        navBarHeight: 64,
      );

  static ListTileThemeData listTile(TvcPalette p, TvcTokens k, TextTheme t) => ListTileThemeData(
        minTileHeight: 56,
        contentPadding: EdgeInsets.symmetric(horizontal: k.gutter),
        titleTextStyle: t.bodyLarge?.copyWith(color: p.onSurface, fontWeight: FontWeight.w500),
        subtitleTextStyle: t.bodyMedium?.copyWith(color: p.onSurfaceVariant),
        iconColor: p.onSurfaceVariant,
      );

  static FloatingActionButtonThemeData fab(TvcPalette p, TextTheme t) => FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        elevation: 2,
        highlightElevation: 4,
        shape: const StadiumBorder(),
        extendedTextStyle: t.labelLarge,
        extendedPadding: const EdgeInsets.symmetric(horizontal: 20),
        sizeConstraints: const BoxConstraints.tightFor(width: 56, height: 56),
        extendedSizeConstraints: const BoxConstraints(minHeight: 56, minWidth: 80),
      );
}
