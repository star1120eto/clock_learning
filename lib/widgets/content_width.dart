import 'package:flutter/material.dart';

/// タブレット（iPad）とみなす最短辺の論理ピクセル。
const double kTabletBreakpoint = 600;

/// 画面の最短辺がタブレット相当か。
bool isTabletSize(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide >= kTabletBreakpoint;

/// コンテンツの横幅に上限を設け、画面の中央に寄せるウィジェット。
///
/// iPhone 向けに作った画面を iPad にそのまま広げると、カードやボタンが
/// 横幅いっぱいに間延びする。幅が [maxWidth] 以下の端末（iPhone）では
/// 何も変わらず、広い端末でだけ中央の読みやすい幅に収める。
///
/// [fillHeight] が `true` のときは、縦方向は親の高さいっぱいに広げる
/// （`ListView` や `Expanded` を含む子向け）。
class ContentWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final bool fillHeight;

  const ContentWidth({
    super.key,
    required this.child,
    this.maxWidth = 640,
    this.fillHeight = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 幅は「上限」と「親の幅」の小さいほうに固定する（子が内容幅に縮まないように）
        final width = constraints.maxWidth.isFinite
            ? (constraints.maxWidth < maxWidth
                  ? constraints.maxWidth
                  : maxWidth)
            : maxWidth;
        return Align(
          alignment: fillHeight ? Alignment.topCenter : Alignment.center,
          child: SizedBox(
            width: width,
            height: fillHeight && constraints.maxHeight.isFinite
                ? constraints.maxHeight
                : null,
            child: child,
          ),
        );
      },
    );
  }
}
