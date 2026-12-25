import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

void main() {
  test('direction feeds palette, shape, fonts and motion into the theme', () {
    const d = TvcDirection(
      id: 't',
      name: 'Test',
      light: TvcPalette.freshLight,
      dark: TvcPalette.freshDark,
      displayFamily: 'Disp',
      bodyFamily: 'Body',
      radii: TvcRadii(lg: 40),
      motionScale: 2,
    );
    final t = d.theme(Brightness.dark);
    expect(t.colorScheme.primary, TvcPalette.freshDark.primary);
    expect(t.extension<TvcTokens>()!.radiusLg, 40);
    expect(t.extension<TvcTokens>()!.base, const Duration(milliseconds: 500));
    expect(t.textTheme.displayLarge!.fontFamily, 'packages/tvc_core/Disp');
    expect(t.textTheme.bodyLarge!.fontFamily, 'packages/tvc_core/Body');
  });
}
