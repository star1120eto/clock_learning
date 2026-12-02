import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ペアレンタルゲート（保護者確認）
///
/// 子ども向けアプリで、課金導線や外部リンクなど「子どもが単独で実行すべきでない
/// 操作」の前に表示する確認ダイアログ。
///
/// 対象年齢（4〜8歳）が突破できないよう、以下の設計にしている:
/// - 説明文をすべて漢字表記にする（未就学〜低学年は読めない）
/// - 2桁 − 1桁のやさしい引き算を、選択肢ではなく数値入力で回答させる
/// - 誤答は [_maxAttempts] 回までとし、超えたら閉じる
class ParentalGate {
  ParentalGate._();

  static const int _maxAttempts = 3;

  /// 答えの最大桁数（答えは最大 98）。
  static const int _maxDigits = 3;

  /// ペアレンタルゲートを表示し、突破できた場合のみ `true` を返す。
  ///
  /// キャンセル・誤答回数超過・ダイアログ外タップの場合は `false`。
  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ParentalGateDialog(),
    );
    return result ?? false;
  }

  /// ゲートを突破した場合のみ [action] を実行するヘルパー。
  ///
  /// 呼び出し側で `context.mounted` を確認する手間を省くため、
  /// [action] は突破後に `mounted` が真である場合のみ実行される。
  static Future<void> guard(BuildContext context, VoidCallback action) async {
    final passed = await show(context);
    if (!passed || !context.mounted) return;
    action();
  }
}

class _ParentalGateDialog extends StatefulWidget {
  const _ParentalGateDialog();

  @override
  State<_ParentalGateDialog> createState() => _ParentalGateDialogState();
}

class _ParentalGateDialogState extends State<_ParentalGateDialog> {
  final _controller = TextEditingController();
  final _random = Random();

  late int _left;
  late int _right;
  int _attempts = 0;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _generateQuestion();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _generateQuestion() {
    // 11〜99 − 1〜9（保育園・幼稚園児でも解ける、やさしい引き算）。
    // 答えは常に正の数になる。
    _left = 11 + _random.nextInt(89);
    _right = 1 + _random.nextInt(9);
    _controller.clear();
  }

  /// テンキーの数字を末尾に追加する（答えは最大 [_maxDigits] 桁）。
  void _onDigit(String digit) {
    if (_controller.text.length >= ParentalGate._maxDigits) return;
    setState(() {
      _controller.text = '${_controller.text}$digit';
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    });
  }

  void _onDelete() {
    final text = _controller.text;
    if (text.isEmpty) return;
    setState(() {
      _controller.text = text.substring(0, text.length - 1);
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    });
  }

  void _onSubmit() {
    final answer = int.tryParse(_controller.text.trim());
    if (answer == _left - _right) {
      Navigator.of(context).pop(true);
      return;
    }

    _attempts++;
    if (_attempts >= ParentalGate._maxAttempts) {
      Navigator.of(context).pop(false);
      return;
    }

    setState(() {
      _hasError = true;
      _generateQuestion();
    });
  }

  @override
  Widget build(BuildContext context) {
    final remaining = ParentalGate._maxAttempts - _attempts;

    return AlertDialog(
      scrollable: true,
      title: const Text(
        '保護者の方へ',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'この先は保護者の方向けの内容です。'
            'お子様による誤操作を防ぐため、下記の計算にお答えください。',
            style: TextStyle(fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 20),
          Center(
            child: Semantics(
              label: '$_left ひく $_right は？',
              child: ExcludeSemantics(
                child: Text(
                  '$_left − $_right = ?',
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            // iPad ではシステムキーボードが出ないことがあるため、画面内のテンキーで
            // 入力させる。ハードウェアキーボードからの入力は引き続き受け付ける。
            keyboardType: TextInputType.none,
            showCursor: true,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(ParentalGate._maxDigits),
            ],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24),
            decoration: InputDecoration(
              hintText: '答えを入力',
              border: const OutlineInputBorder(),
              errorText: _hasError ? '答えが違います（残り $remaining 回）' : null,
            ),
            onSubmitted: (_) => _onSubmit(),
          ),
          const SizedBox(height: 12),
          _GateKeypad(onDigit: _onDigit, onDelete: _onDelete),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('キャンセル'),
        ),
        ElevatedButton(onPressed: _onSubmit, child: const Text('確認')),
      ],
    );
  }
}

/// ペアレンタルゲート用の画面内テンキー（0〜9 と削除）。
///
/// システムキーボードに頼らず、どの端末でも確実に答えを入力できるようにする。
class _GateKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  const _GateKeypad({required this.onDigit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    Widget key(String digit) => _GateKey(
      key: Key('gate-key-$digit'),
      onTap: () => onDigit(digit),
      child: Text(
        digit,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
    );

    Widget row(List<Widget> children) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row([key('1'), key('2'), key('3')]),
        row([key('4'), key('5'), key('6')]),
        row([key('7'), key('8'), key('9')]),
        row([
          const SizedBox.shrink(),
          key('0'),
          _GateKey(
            key: const Key('gate-key-delete'),
            onTap: onDelete,
            child: const Icon(Icons.backspace_outlined),
          ),
        ]),
      ],
    );
  }
}

class _GateKey extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;

  const _GateKey({super.key, required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: FilledButton.tonal(
        onPressed: onTap,
        style: FilledButton.styleFrom(padding: EdgeInsets.zero),
        child: child,
      ),
    );
  }
}
