import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/main.dart';

void main() {
  testWidgets('shows OpenPace in the app bar', (tester) async {
    await tester.pumpWidget(const OpenPaceApp());
    expect(find.text('OpenPace'), findsOneWidget);
  });
}
