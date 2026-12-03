import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viral_black_cat_flutter_prototype/app.dart';

void main() {
  testWidgets('video lab opens with bonking clip selected', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;

    await tester.pumpWidget(const ViralBlackCatPrototypeApp());

    expect(find.text('BLACK CAT VIDEO LAB'), findsOneWidget);
    expect(find.text('BONKING CAT • CONTINUOUS LOOP'), findsOneWidget);
    expect(
      find.text('The chroma-key video renderer is currently Android-only.'),
      findsOneWidget,
    );

    await tester.tap(find.text('CLAPPING CAT'));
    await tester.pumpAndSettle();

    expect(find.text('CLAPPING CAT • PLAYS ONCE'), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });
}
