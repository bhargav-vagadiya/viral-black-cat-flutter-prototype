import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:viral_black_cat_flutter_prototype/app.dart';

void main() {
  testWidgets('game home screen renders and can start a round', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await tester.view.setPhysicalSize(const Size(900, 1600));
    await tester.view.setDevicePixelRatio(1);
    await tester.pumpWidget(const ViralBlackCatPrototypeApp());
    expect(find.text('BLACK CAT'), findsOneWidget);
    expect(find.text('START GAME'), findsOneWidget);
    await tester.tap(find.text('START GAME'));
    await tester.pump();
    expect(find.text('BONK!'), findsOneWidget);
    await tester.view.resetPhysicalSize();
    await tester.view.resetDevicePixelRatio();
    debugDefaultTargetPlatformOverride = null;
  });
}
