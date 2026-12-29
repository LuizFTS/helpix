import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpix/main.dart';

void main() {
  testWidgets('HelpixApp renders placeholder shell', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: HelpixApp()));

    expect(find.text('Helpix'), findsOneWidget);
  });
}
