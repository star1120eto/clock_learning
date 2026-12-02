import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clock_learning/utils/orientation_policy.dart';

void main() {
  group('preferredOrientationsFor', () {
    test('iPhone（最短辺が 600 未満）は縦向きのみ', () {
      for (final shortest in [320.0, 375.0, 393.0, 430.0, 599.9]) {
        expect(
          preferredOrientationsFor(shortest),
          [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown],
          reason: '最短辺 $shortest',
        );
      }
    });

    test('iPad（最短辺が 600 以上）は4方向すべてを許可する', () {
      // iPad mini 744 / iPad 768・810 / Pro 11 834 / Pro 13 1032
      for (final shortest in [600.0, 744.0, 768.0, 834.0, 1032.0]) {
        expect(
          preferredOrientationsFor(shortest),
          containsAll(DeviceOrientation.values),
          reason: '最短辺 $shortest',
        );
      }
    });
  });
}
