import 'dart:ui' show Size;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viral_black_cat_flutter_prototype/app.dart';

void main() {
  testWidgets('ported game opens on its main menu', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const ViralBlackCatPrototypeApp());

    expect(find.text('VIRAL BLACK CAT'), findsOneWidget);
    expect(find.text('TIMING BONK'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('TIMING CALIBRATION'), findsOneWidget);

    debugDefaultTargetPlatformOverride = null;
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
