import 'package:flutter/services.dart';

/// タブレット（iPad）とみなす最短辺の論理ピクセル。
///
/// iPad mini（744）が最小。iPhone の最大（Pro Max など）は 430 前後のため、
/// 600 を境にして十分に区別できる。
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
