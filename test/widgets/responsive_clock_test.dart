import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clock_learning/models/level.dart';
import 'package:clock_learning/widgets/clock_controller.dart';
import 'package:clock_learning/widgets/clock_widget.dart';
import 'package:clock_learning/widgets/responsive_clock.dart';

Future<double> _clockSize(WidgetTester tester, Size screen,
    {double maxSize = 300}) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ResponsiveClock(
          controller: ClockController(),
          level: Level.easy,
          maxSize: maxSize,
        ),
      ),
    ),
  );
  return tester.getSize(find.byType(ClockWidget)).width;
}

void main() {
  group('ResponsiveClock の最大サイズ', () {
    testWidgets('iPhone は指定した maxSize で頭打ちになる', (tester) async {
      expect(await _clockSize(tester, const Size(430, 932)), 300);
    });

    testWidgets('iPad では maxSize を超えて大きく描画する', (tester) async {
      final size = await _clockSize(tester, const Size(1032, 1376));
      expect(size, greaterThan(300));
      expect(size, lessThanOrEqualTo(1032), reason: '画面幅は超えない');
    });

    testWidgets('iPad 横向きでも縦幅に収まる', (tester) async {
      final size = await _clockSize(tester, const Size(1133, 744));
      expect(size, lessThanOrEqualTo(744));
    });
  });
}
