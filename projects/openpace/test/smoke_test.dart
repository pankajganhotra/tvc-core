import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openpace/main.dart';
import 'package:openpace/ui/providers.dart';

void main() {
  testWidgets('shows OpenPace in the app bar', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyProvider.overrideWith((ref) => Stream.value(const [])),
        ],
        child: const OpenPaceApp(),
      ),
    );
    await tester.pump();
    expect(find.text('OpenPace'), findsOneWidget);
  });
}
