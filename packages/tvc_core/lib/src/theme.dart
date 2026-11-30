import 'package:material_ui/material_ui.dart';

/// Light and dark Material 3 themes from one seed colour.
ThemeData tvcTheme(Color seed, {Brightness brightness = Brightness.light}) =>
    ThemeData(
      colorSchemeSeed: seed,
      brightness: brightness,
      useMaterial3: true,
    );
