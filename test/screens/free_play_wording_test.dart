import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:clock_learning/screens/free_play_screen.dart';
import 'package:clock_learning/services/daily_challenge_service.dart';
import 'package:clock_learning/services/sticker_service.dart';
import 'package:clock_learning/services/subscription_service.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('xyz.luan/audioplayers'),
          (call) async => null,
        );
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('じゆうにさわる の時刻表示に漢字の「時」「分」を使わない', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SubscriptionService()),
          ChangeNotifierProvider(create: (_) => StickerService()),
          ChangeNotifierProvider(create: (_) => DailyChallengeService()),
        ],
        child: const MaterialApp(home: FreePlayScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final texts = tester
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data)
        .whereType<String>();
    expect(texts.where((s) => s.contains('時') || s.contains('分')), isEmpty);
    expect(texts.any((s) => s.contains('じ')), isTrue);
  });
}
