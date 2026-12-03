import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tvc_core/tvc_core.dart';

void main() {
  webFrameTests();
  testWidgets('delete dialog enables Delete only after typing DELETE', (
    t,
  ) async {
    bool? result;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async => result = await confirmDeleteAccount(
              c,
              appName: 'Demo',
              what: 'data',
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await t.enterText(find.byKey(const Key('confirmDelete')), 'DELETE');
    await t.pump();
    expect(
      t.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(result, isTrue);
  });

  test('tvcTheme honours brightness', () {
    expect(tvcTheme(TvcPalette.freshDark).brightness, Brightness.dark);
  });
}

void webFrameTests() {
  Future<void> pump(WidgetTester t, double width) async {
    t.view.physicalSize = Size(width, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: WebFrame(child: SizedBox.expand(key: Key('c'))),
      ),
    );
  }

  testWidgets('WebFrame constrains wide screens', (t) async {
    await pump(t, 1200);
    expect(t.getSize(find.byKey(const Key('c'))).width, 560);
  });
  testWidgets('WebFrame paints a dark backdrop at 1440, none at 390', (t) async {
    Color? backdrop() => t
        .widgetList<ColoredBox>(find.descendant(of: find.byType(WebFrame), matching: find.byType(ColoredBox)))
        .map((b) => b.color)
        .where((c) => c == TvcPalette.freshLight.webBackdrop)
        .firstOrNull;
    await pump(t, 1440);
    expect(backdrop(), const Color(0xFF0B0D12));
    await pump(t, 390);
    expect(backdrop(), isNull);
  });
  testWidgets('WebFrame passes narrow screens through', (t) async {
    await pump(t, 400);
    expect(t.getSize(find.byKey(const Key('c'))).width, 400);
  });
}
