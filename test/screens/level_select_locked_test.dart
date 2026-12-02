import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:clock_learning/screens/level_select_screen.dart';
import 'package:clock_learning/screens/paywall_screen.dart';
import 'package:clock_learning/services/subscription_service.dart';

/// プレミアム未加入の状態だけを返す最小のフェイク。
class _FreeUserSubscription extends ChangeNotifier
    implements SubscriptionService {
  @override
  bool get isPremium => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<SubscriptionService>.value(
      value: _FreeUserSubscription(),
      child: const MaterialApp(
        home: LevelSelectScreen(mode: LevelSelectMode.reading),
      ),
    ),
  );
}

void main() {
  group('プレミアム限定レベルをタップしたとき', () {
    for (final name in ['ふつう', 'むずかしい']) {
      testWidgets('$name: ペアレンタルゲートではなく案内モーダルだけが出る', (tester) async {
        await _pump(tester);

        await tester.tap(find.text(name));
        await tester.pumpAndSettle();

        expect(find.text('保護者の方へ'), findsNothing,
            reason: '案内するだけなので計算問題は不要');
        expect(find.byType(TextField), findsNothing);
        expect(find.textContaining('プレミアムプラン'), findsWidgets);
        expect(find.text('とじる'), findsOneWidget);
        expect(find.byType(PaywallScreen), findsNothing,
            reason: '課金画面へは遷移しない');
      });

      testWidgets('$name: 「とじる」でモーダルが閉じる', (tester) async {
        await _pump(tester);

        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        await tester.tap(find.text('とじる'));
        await tester.pumpAndSettle();

        expect(find.text('とじる'), findsNothing);
        expect(find.byType(LevelSelectScreen), findsOneWidget);
      });
    }

    testWidgets('下のバナーから課金画面へ進むときは、従来どおりペアレンタルゲートを通す',
        (tester) async {
      await _pump(tester);
      await tester.scrollUntilVisible(
        find.textContaining('プレミアムプランでもっとたのしもう'),
        200,
      );

      await tester.tap(find.textContaining('プレミアムプランでもっとたのしもう'));
      await tester.pumpAndSettle();

      expect(find.text('保護者の方へ'), findsOneWidget);
    });
  });
}
