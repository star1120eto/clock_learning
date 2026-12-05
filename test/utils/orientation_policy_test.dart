import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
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

  group('iPhone Duo（折りたたみ）', () {
    test('閉じた状態の外側ディスプレイ（466x678）は縦向きのみ', () {
      expect(
        preferredOrientationsFor(466),
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown],
      );
    });

    test('開いた状態の内側ディスプレイ（626x890）は4方向すべてを許可する', () {
      expect(
        preferredOrientationsFor(626),
        containsAll(DeviceOrientation.values),
      );
    });
  });

  group('OrientationPolicyObserver', () {
    testWidgets('画面サイズが変わる（開く・閉じる）たびに向きを決め直す', (tester) async {
      final applied = <List<DeviceOrientation>>[];
      tester.view.devicePixelRatio = 3.0;
      tester.view.physicalSize = const Size(466 * 3, 678 * 3);
      addTearDown(tester.view.reset);

      final observer = OrientationPolicyObserver(
        apply: (o) async => applied.add(o),
      );
      WidgetsBinding.instance.addObserver(observer);
      addTearDown(() => WidgetsBinding.instance.removeObserver(observer));
      await observer.applyCurrent();

      // 開く（内側ディスプレイ）
      tester.view.physicalSize = const Size(626 * 3, 890 * 3);
      await tester.pump();
      // 閉じる（外側ディスプレイ）
      tester.view.physicalSize = const Size(466 * 3, 678 * 3);
      await tester.pump();

      expect(applied, [
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown],
        DeviceOrientation.values,
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown],
      ]);
    });

    testWidgets('向きの方針が変わらないサイズ変更では設定し直さない', (tester) async {
      final applied = <List<DeviceOrientation>>[];
      tester.view.devicePixelRatio = 3.0;
      tester.view.physicalSize = const Size(626 * 3, 890 * 3);
      addTearDown(tester.view.reset);

      final observer = OrientationPolicyObserver(
        apply: (o) async => applied.add(o),
      );
      WidgetsBinding.instance.addObserver(observer);
      addTearDown(() => WidgetsBinding.instance.removeObserver(observer));
      await observer.applyCurrent();

      // 内側ディスプレイのまま横向きに回転
      tester.view.physicalSize = const Size(890 * 3, 626 * 3);
      await tester.pump();

      expect(applied, [DeviceOrientation.values]);
    });
  });
}
