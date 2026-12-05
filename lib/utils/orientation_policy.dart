import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// タブレット（iPad）とみなす最短辺の論理ピクセル。
///
/// iPad mini（744）が最小。iPhone の最大（Pro Max など）は 430 前後のため、
/// 600 を境にして十分に区別できる。
///
/// iPhone Duo（折りたたみ）は、閉じた外側ディスプレイ（約 466x678）が iPhone 扱い、
/// 開いた内側ディスプレイ（約 626x890）がタブレット扱いになる。
const double kTabletShortestSide = 600;

/// 端末の最短辺（論理ピクセル）から、許可する画面の向きを決める。
///
/// - iPhone: 縦向きのみ（時計の操作や入力画面が縦持ちを前提にしているため）
/// - iPad: 4方向すべて。iPad で縦向き固定のままにすると、マルチタスク非対応
///   （全画面専用）の扱いになり、App Store の審査でも指摘されやすい。
List<DeviceOrientation> preferredOrientationsFor(double shortestSide) {
  if (shortestSide >= kTabletShortestSide) {
    return DeviceOrientation.values;
  }
  return const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown];
}

/// 画面サイズの変化（iPhone Duo を開く・閉じるなど）に合わせて、
/// 許可する画面の向きを決め直す。
///
/// 起動時に一度だけ決めると、閉じた状態で起動して開いたときに横向きにできず、
/// 開いた状態で起動して閉じたときに外側ディスプレイで横向きのままになる。
class OrientationPolicyObserver with WidgetsBindingObserver {
  OrientationPolicyObserver({
    Future<void> Function(List<DeviceOrientation>)? apply,
  }) : _apply = apply ?? SystemChrome.setPreferredOrientations;

  final Future<void> Function(List<DeviceOrientation>) _apply;
  List<DeviceOrientation>? _current;

  /// 現在の画面サイズから向きを決めて反映する。方針が変わらなければ何もしない。
  Future<void> applyCurrent() async {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return;
    final view = views.first;
    if (view.devicePixelRatio == 0) return;
    final shortestSide = view.physicalSize.shortestSide / view.devicePixelRatio;
    if (shortestSide == 0) return;
    final next = preferredOrientationsFor(shortestSide);
    if (_current != null && listEquals(_current, next)) return;
    _current = next;
    await _apply(next);
  }

  @override
  void didChangeMetrics() {
    applyCurrent();
  }
}
