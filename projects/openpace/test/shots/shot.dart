import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openpace/ui/palette.dart';
import 'package:tvc_core/testing.dart';

const _key = ValueKey('shot');

/// Phone pictures for the ticket: light and dark, 360 and 412 wide, text at 130%.
/// Saved to build/shots/`name-mode-width`.png and uploaded by CI.
Future<void> shootAll(
  WidgetTester t,
  String name,
  Widget Function() screen, {
  Future<void> Function(WidgetTester)? before,
  double height = 800,
}) async {
  for (final dark in [false, true]) {
    for (final w in [360.0, 412.0]) {
      await pumpThemed(
        t,
        RepaintBoundary(key: _key, child: screen()),
        brightness: dark ? Brightness.dark : Brightness.light,
        palette: dark ? openPaceDark : openPaceLight,
        textScale: 1.3,
        size: Size(w, height),
        scaffold: false,
        settle: false,
      );
      if (before != null) await before(t);
      final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(_key));
      await t.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final f = File(
          'build/shots/$name-${dark ? 'dark' : 'light'}-${w.round()}.png',
        );
        await f.parent.create(recursive: true);
        await f.writeAsBytes(bytes!.buffer.asUint8List());
      });
    }
  }
}
