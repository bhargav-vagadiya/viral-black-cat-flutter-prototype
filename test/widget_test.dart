import 'dart:ui' show Size;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viral_black_cat_flutter_prototype/app.dart';

void main() {
  testWidgets('ported game opens on its main menu', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await tester.view.setPhysicalSize(const Size(900, 1200));
    await tester.view.setDevicePixelRatio(1);

    await tester.pumpWidget(const ViralBlackCatPrototypeApp());

    expect(find.text('VIRAL BLACK CAT'), findsOneWidget);
    expect(find.text('TIMING BONK'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('TIMING CALIBRATION'), findsOneWidget);

    debugDefaultTargetPlatformOverride = null;
    await tester.view.resetPhysicalSize();
    await tester.view.resetDevicePixelRatio();
  });
}
