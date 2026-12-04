import 'package:flutter_test/flutter_test.dart';
import 'package:viral_black_cat/main.dart';

void main() {
  testWidgets('Axe Attack game opens with clear instructions and BONK control', (tester) async {
    await tester.pumpWidget(const ViralBlackCatApp());
    expect(find.text('VIRAL BLACK CAT'), findsOneWidget);
    expect(find.textContaining('TAP WHEN THE TARGET'), findsOneWidget);
    expect(find.textContaining('BONK NOW'), findsOneWidget);
  });
}
