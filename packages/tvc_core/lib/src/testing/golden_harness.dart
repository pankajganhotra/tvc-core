// flutter_test is a dev dependency of tvc_core; this file is only for tests, exported from
// package:tvc_core/testing.dart (not from the main barrel).
// ignore_for_file: depend_on_referenced_packages
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

const _fonts = {
  'packages/tvc_core/Inter': ['Inter-Regular', 'Inter-Medium', 'Inter-SemiBold'],
  'packages/tvc_core/Fraunces': ['Fraunces-Variable'],
  'packages/tvc_core/PlusJakartaSans': ['PlusJakartaSans-SemiBold', 'PlusJakartaSans-Bold', 'PlusJakartaSans-ExtraBold'],
};

bool _loaded = false;

/// Loads the bundled Inter and Plus Jakarta Sans so goldens render the same on every machine.
/// [pumpThemed] calls it; call it yourself only for custom harnesses.
Future<void> loadTvcFonts() async {
  if (_loaded) return;
  for (final e in _fonts.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(_read('fonts/$f.ttf'));
    }
    await loader.load();
  }
  // Icons render as boxes in tests unless the icon font is loaded too.
  try {
    final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  } catch (_) {
    // No icon font in this bundle (app without uses-material-design): goldens show boxes.
  }
  _loaded = true;
}

Future<ByteData> _read(String path) async {
  try {
    return await rootBundle.load('packages/tvc_core/$path');
  } catch (_) {
    // Inside tvc_core's own tests the asset is a plain file relative to the package root.
    final bytes = await File(path).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

/// Pumps [widget] inside a [MaterialApp] with the TVC theme at a phone-sized surface, for goldens.
/// [palette] defaults to fresh light/dark by [brightness]; [textScale] 2.0 is the 200% check.
/// Pass `settle: false` when the widget animates forever (loading spinner, skeleton).
Future<void> pumpThemed(
  WidgetTester tester,
  Widget widget, {
  Brightness brightness = Brightness.light,
  TvcPalette? palette,
  TvcDirection? direction,
  double textScale = 1.0,
  Size size = const Size(390, 844),
  bool scaffold = true,
  bool settle = true,
}) async {
  if (!_loaded) {
    // The engine reports the new fonts a moment later; wait so it lands inside this test.
    await tester.runAsync(() async {
      await loadTvcFonts();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
  }
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // flutter_test draws elevation as a hard black outline by default; goldens are design specs,
  // so render real soft shadows instead.
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = true);
  final p = palette ?? (brightness == Brightness.dark ? TvcPalette.freshDark : TvcPalette.freshLight);
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: direction?.theme(brightness) ?? tvcTheme(p),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: scaffold ? Scaffold(body: widget) : widget,
  ));
  // [settle] false: for widgets with endless animations (spinners, skeleton pulse).
  settle ? await tester.pumpAndSettle() : await tester.pump(const Duration(milliseconds: 400));
}
