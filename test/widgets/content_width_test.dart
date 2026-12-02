import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:clock_learning/widgets/content_width.dart';

Future<void> _pump(WidgetTester tester, Size size, Widget child) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
}

void main() {
  const key = Key('content');

  testWidgets('iPhone の幅では何も狭めない', (tester) async {
    await _pump(
      tester,
      const Size(390, 844),
      const ContentWidth(maxWidth: 640, child: SizedBox(key: key, height: 10)),
    );
    expect(tester.getSize(find.byKey(key)).width, 390);
  });

  testWidgets('iPad の幅では上限幅に収め、中央に寄せる', (tester) async {
    await _pump(
      tester,
      const Size(1032, 1376),
      const ContentWidth(maxWidth: 640, child: SizedBox(key: key, height: 10)),
    );
    expect(tester.getSize(find.byKey(key)).width, 640);
    expect(tester.getCenter(find.byKey(key)).dx, 1032 / 2);
  });

  testWidgets('fillHeight は縦いっぱいに広げる（ListView が使える）', (tester) async {
    await _pump(
      tester,
      const Size(1032, 1376),
      ContentWidth(
        maxWidth: 640,
        fillHeight: true,
        child: ListView(children: const [SizedBox(key: key, height: 10)]),
      ),
    );
    expect(tester.getSize(find.byType(ListView)).width, 640);
    expect(tester.getSize(find.byType(ListView)).height, 1376 - 0);
  });

  test('isTabletSize の境界', () {
    // 600 未満は iPhone、600 以上はタブレット扱い（定数の値を固定する）
    expect(kTabletBreakpoint, 600);
  });
}
