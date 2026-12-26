import 'package:material_ui/material_ui.dart';

import 'mobile/mobile.dart';
import 'theme/component_themes.dart';
import 'theme/palette.dart';
import 'theme/shape.dart';
import 'theme/tokens.dart';
import 'theme/typography.dart';

export 'theme/direction.dart';
export 'theme/palette.dart';
export 'theme/shape.dart';
export 'theme/tokens.dart';
export 'theme/typography.dart';

/// The TVC design-system theme for [palette] (brightness comes from the palette). Pass [tokens]
/// to change spacing, radii or motion; [displayFamily] swaps the display face (see
/// [TvcTypography.textTheme]).
ThemeData tvcTheme(TvcPalette palette, {TvcTokens? tokens, String? displayFamily, String? displayPackage, String? bodyFamily, String? bodyPackage, TvcShape? shape, TextTheme Function(TextTheme base)? adjustText}) {
  final k = tokens ?? TvcTokens.fromPalette(palette);
  final scheme = palette.colorScheme;
  var text = TvcTypography.textTheme(displayFamily: displayFamily, displayPackage: displayPackage, bodyFamily: bodyFamily, bodyPackage: bodyPackage);
  if (adjustText != null) text = adjustText(text);
  text = text.apply(bodyColor: palette.onSurface, displayColor: palette.onSurface);
  return ThemeData(
    useMaterial3: true,
    brightness: palette.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.surface,
    canvasColor: palette.surface,
    textTheme: text,
    splashFactory: InkSparkle.splashFactory,
    filledButtonTheme: TvcComponentThemes.filledButton(palette, text),
    outlinedButtonTheme: TvcComponentThemes.outlinedButton(palette, text),
    textButtonTheme: TvcComponentThemes.textButton(palette, text),
    chipTheme: TvcComponentThemes.chip(palette, k, text),
    inputDecorationTheme: TvcComponentThemes.input(palette, k, text),
    bottomSheetTheme: TvcComponentThemes.bottomSheet(palette, k),
    cardTheme: TvcComponentThemes.card(palette, k),
    navigationBarTheme: TvcComponentThemes.navigationBar(palette, text),
    dialogTheme: TvcComponentThemes.dialog(palette, k, text),
    snackBarTheme: TvcComponentThemes.snackBar(palette, k, text),
    listTileTheme: TvcComponentThemes.listTile(palette, k, text),
    floatingActionButtonTheme: TvcComponentThemes.fab(palette, text),
    pageTransitionsTheme: TvcMotion.pageTransitions,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    extensions: [k, TvcComponentThemes.woltSheet(palette, k), ?shape],
  );
}

/// Old behaviour of `tvcTheme`: Material 3 from one seed colour.
@Deprecated('Use tvcTheme(TvcPalette.freshLight / freshDark). Removed in 0.5.0.')
ThemeData tvcSeedTheme(Color seed, {Brightness brightness = Brightness.light}) =>
    ThemeData(colorSchemeSeed: seed, brightness: brightness, useMaterial3: true);
