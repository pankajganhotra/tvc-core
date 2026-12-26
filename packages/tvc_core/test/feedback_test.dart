import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tvc_core/tvc_core.dart';

void main() {
  test('friendly errors never echo the exception', () {
    final msg = tvcFriendlyError(Exception('FirebaseException: [cloud_firestore/unavailable] boom'), action: 'save the expense');
    expect(msg, "Couldn't save the expense. Check your connection and try again.");
    expect(msg.contains('Exception'), isFalse);
  });

  test('rules: empty, wrong, right', () {
    final r = TvcRules.amount();
    expect(r(''), 'Enter an amount');
    expect(r('abc'), isNotNull);
    expect(r('1,250'), isNull);
    expect(TvcRules.email()('a@b'), isNotNull);
    expect(TvcRules.email()('a@b.in'), isNull);
  });

  testWidgets('form: names mistakes, focuses first wrong field, keeps typed text', (t) async {
    final form = TvcForm([TvcFormField(TvcRules.required('Enter a title')), TvcFormField(TvcRules.amount())]);
    addTearDown(form.dispose);
    await t.pumpWidget(MaterialApp(theme: tvcTheme(TvcPalette.freshLight), 
      home: Scaffold(
        body: Column(children: [
          for (final f in form.fields)
            ValueListenableBuilder<String?>(
              valueListenable: f.error,
              builder: (_, e, _) => TvcTextField(label: 'f', controller: f.controller, focusNode: f.focus, errorText: e),
            ),
        ]),
      ),
    ));
    form.fields[1].controller.text = 'abc';
    expect(form.validate(), isFalse);
    await t.pump();
    expect(find.text('Enter a title'), findsOneWidget);
    expect(find.text('Enter an amount above 0, like 250'), findsOneWidget);
    expect(form.fields[0].focus.hasFocus, isTrue);
    expect(form.fields[1].controller.text, 'abc');
    form.fields[0].controller.text = 'Dinner';
    form.fields[1].controller.text = '250';
    await t.pump();
    expect(form.validate(), isTrue);
    expect(form.firstMistake, isNull);
  });

  testWidgets('feedback: done, failed (plain words), run', (t) async {
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(theme: tvcTheme(TvcPalette.freshLight), home: Scaffold(body: Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    }))));
    var undone = false;
    TvcFeedback.done(ctx, 'Expense deleted', onUndo: () => undone = true);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('Expense deleted'), findsOneWidget);
    await t.tap(find.text('Undo'));
    expect(undone, isTrue);
    final ok = await TvcFeedback.run(ctx, () async => throw Exception('raw'), success: 'Saved', action: 'save it');
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(ok, isFalse);
    expect(find.textContaining('raw'), findsNothing);
    expect(find.textContaining("Couldn't save it"), findsOneWidget);
  });
}
