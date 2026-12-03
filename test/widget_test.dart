import 'package:flutter_test/flutter_test.dart';
import 'package:viral_black_cat_flutter_prototype/app.dart';

void main() {
  testWidgets('prototype screen renders', (tester) async {
    await tester.pumpWidget(const ViralBlackCatPrototypeApp());
    expect(find.text('VIRAL BLACK CAT LAB'), findsOneWidget);
  });
}
