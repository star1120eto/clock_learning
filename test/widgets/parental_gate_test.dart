import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clock_learning/widgets/parental_gate.dart';

/// ダイアログに表示されている「NN − N = ?」から正解を取り出す
int _answerFromQuestion(WidgetTester tester) {
  final text = tester
      .widgetList<Text>(find.byType(Text))
      .map((w) => w.data)
      .whereType<String>()
      .firstWhere((s) => s.contains('−'));
  final match = RegExp(r'(\d+)\s*−\s*(\d+)').firstMatch(text)!;
  return int.parse(match.group(1)!) - int.parse(match.group(2)!);
}

/// ゲートを開くだけのテスト用ホスト
Widget _host(void Function(bool) onResult) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () async => onResult(await ParentalGate.show(context)),
          child: const Text('open'),
        ),
      ),
    ),
  );
}

void main() {
  group('ParentalGate', () {
    testWidgets('2桁ひく1桁のやさしい引き算で、答えは必ず正の数', (tester) async {
      for (var i = 0; i < 30; i++) {
        await tester.pumpWidget(_host((_) {}));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        final text = tester
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data)
            .whereType<String>()
            .firstWhere((s) => s.contains('−'));
        final m = RegExp(r'(\d+)\s*−\s*(\d+)').firstMatch(text)!;
        final left = int.parse(m.group(1)!);
        final right = int.parse(m.group(2)!);
        expect(left, inInclusiveRange(10, 99));
        expect(right, inInclusiveRange(1, 9));
        expect(left - right, greaterThan(0));
        await tester.tap(find.text('キャンセル'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('正解を入力すると true を返す', (tester) async {
      bool? result;
      await tester.pumpWidget(_host((r) => result = r));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('保護者の方へ'), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        '${_answerFromQuestion(tester)}',
      );
      await tester.tap(find.text('確認'));
      await tester.pumpAndSettle();

      expect(result, isTrue);
      expect(find.text('保護者の方へ'), findsNothing);
    });

    testWidgets('キャンセルすると false を返す', (tester) async {
      bool? result;
      await tester.pumpWidget(_host((r) => result = r));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('キャンセル'));
      await tester.pumpAndSettle();

      expect(result, isFalse);
    });

    testWidgets('誤答するとエラーを表示し、問題が差し替わる', (tester) async {
      await tester.pumpWidget(_host((_) {}));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final firstAnswer = _answerFromQuestion(tester);
      await tester.enterText(find.byType(TextField), '${firstAnswer + 1}');
      await tester.tap(find.text('確認'));
      await tester.pumpAndSettle();

      // ダイアログは開いたままで、残り回数つきのエラーが出る
      expect(find.text('保護者の方へ'), findsOneWidget);
      expect(find.textContaining('答えが違います'), findsOneWidget);
      // 入力欄はクリアされている
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
    });

    testWidgets('3回誤答すると false を返して閉じる', (tester) async {
      bool? result;
      await tester.pumpWidget(_host((r) => result = r));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      for (var i = 0; i < 3; i++) {
        await tester.enterText(
          find.byType(TextField),
          '${_answerFromQuestion(tester) + 1}',
        );
        await tester.tap(find.text('確認'));
        await tester.pumpAndSettle();
      }

      expect(result, isFalse);
      expect(find.text('保護者の方へ'), findsNothing);
    });

    testWidgets('ダイアログ外タップでは閉じない', (tester) async {
      await tester.pumpWidget(_host((_) {}));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.text('保護者の方へ'), findsOneWidget);
    });
  });

  group('ParentalGate の画面内テンキー（システムキーボードに依存しない）', () {
    /// 答えを1桁ずつテンキーでタップする
    Future<void> tapDigits(WidgetTester tester, int value) async {
      for (final ch in '$value'.split('')) {
        await tester.tap(find.byKey(Key('gate-key-$ch')));
        await tester.pump();
      }
    }

    testWidgets('システムキーボードは出さない設定になっている', (tester) async {
      await tester.pumpWidget(_host((_) {}));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byType(TextField)).keyboardType,
        TextInputType.none,
        reason: 'iPad ではキーボードが出ないことがあるため、テンキーで入力させる',
      );
    });

    testWidgets('0〜9 のキーと削除キーが表示される', (tester) async {
      await tester.pumpWidget(_host((_) {}));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      for (var d = 0; d <= 9; d++) {
        expect(find.byKey(Key('gate-key-$d')), findsOneWidget);
      }
      expect(find.byKey(const Key('gate-key-delete')), findsOneWidget);
    });

    testWidgets('テンキーで正解を入力して確認すると true を返す', (tester) async {
      bool? result;
      await tester.pumpWidget(_host((r) => result = r));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tapDigits(tester, _answerFromQuestion(tester));
      await tester.tap(find.text('確認'));
      await tester.pumpAndSettle();

      expect(result, isTrue);
    });

    testWidgets('削除キーで1文字ずつ消せる', (tester) async {
      await tester.pumpWidget(_host((_) {}));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('gate-key-1')));
      await tester.tap(find.byKey(const Key('gate-key-2')));
      await tester.pump();
      TextEditingController c() =>
          tester.widget<TextField>(find.byType(TextField)).controller!;
      expect(c().text, '12');

      await tester.tap(find.byKey(const Key('gate-key-delete')));
      await tester.pump();
      expect(c().text, '1');
    });

    for (final size in const [
      Size(320, 568), // iPhone SE
      Size(430, 932),
      Size(744, 1133), // iPad mini
      Size(1133, 744), // iPad mini 横向き
    ]) {
      testWidgets('${size.width.toInt()}x${size.height.toInt()} でもオーバーフローしない', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_host((_) {}));
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('gate-key-0')), findsOneWidget);
      });
    }

    testWidgets('入力は3桁まで（答えは最大でも3桁）', (tester) async {
      await tester.pumpWidget(_host((_) {}));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      for (final d in ['1', '2', '3', '4', '5']) {
        await tester.tap(find.byKey(Key('gate-key-$d')));
      }
      await tester.pump();

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '123',
      );
    });

    testWidgets('テンキーで誤答すると問題が差し替わり、3回で閉じる', (tester) async {
      bool? result;
      await tester.pumpWidget(_host((r) => result = r));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      for (var i = 0; i < 3; i++) {
        await tapDigits(tester, _answerFromQuestion(tester) + 1);
        await tester.tap(find.text('確認'));
        await tester.pumpAndSettle();
      }

      expect(result, isFalse);
      expect(find.text('保護者の方へ'), findsNothing);
    });
  });
}
