import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tvc_core/tvc_core.dart';

void main() {
  testWidgets('delete dialog enables Delete only after typing DELETE', (t) async {
    bool? result;
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => result = await confirmDeleteAccount(c, appName: 'Demo', what: 'data'),
          child: const Text('go'),
        ),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    await t.enterText(find.byKey(const Key('confirmDelete')), 'DELETE');
    await t.pump();
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNotNull);
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(result, isTrue);
  });

  test('tvcTheme honours brightness', () {
    expect(tvcTheme(Colors.green, brightness: Brightness.dark).brightness, Brightness.dark);
  });
}
