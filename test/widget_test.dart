import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:viral_black_cat_flutter_prototype/app.dart';

void main() {
  testWidgets('BONK RUSH opens with the combat HUD', (tester) async {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(const ViralBlackCatPrototypeApp());
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('BONK RUSH'), findsOneWidget);
    expect(find.text('BONK'), findsAtLeastNWidgets(1));
    expect(find.text('TIME'), findsOneWidget);
    expect(find.text('SCORE'), findsOneWidget);
    expect(find.text('COMBO'), findsOneWidget);

    debugDefaultTargetPlatformOverride = null;
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
