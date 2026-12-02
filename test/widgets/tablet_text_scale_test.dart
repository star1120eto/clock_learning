import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clock_learning/widgets/content_width.dart';

Future<double> _scaleSeenByChild(
  WidgetTester tester,
  Size screen, {
  double userScale = 1.0,
}) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = userScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  late double seen;
  await tester.pumpWidget(
    MaterialApp(
      builder: tabletAppBuilder,
      home: Builder(
        builder: (context) {
          seen = MediaQuery.textScalerOf(context).scale(10) / 10;
          return const SizedBox();
        },
      ),
    ),
  );
  return seen;
}

void main() {
  group('tabletAppBuilder（iPad の文字拡大）', () {
    testWidgets('iPhone では文字サイズを変えない', (tester) async {
      expect(await _scaleSeenByChild(tester, const Size(430, 932)), 1.0);
    });

    testWidgets('iPad では文字を一定倍率で大きくする', (tester) async {
      expect(
        await _scaleSeenByChild(tester, const Size(1032, 1376)),
        closeTo(kTabletTextScale, 0.001),
      );
    });

    testWidgets('利用者の文字サイズ設定（拡大）も掛け合わせて尊重する', (tester) async {
      expect(
        await _scaleSeenByChild(tester, const Size(1032, 1376), userScale: 1.3),
        closeTo(1.3 * kTabletTextScale, 0.001),
      );
    });
  });
}
