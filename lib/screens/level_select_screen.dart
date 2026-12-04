import 'package:clock_learning/widgets/content_width.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:clock_learning/models/level.dart';
import 'package:clock_learning/screens/game_screen.dart';
import 'package:clock_learning/screens/clock_reading_screen.dart';
import 'package:clock_learning/screens/paywall_screen.dart';
import 'package:clock_learning/services/subscription_service.dart';
import 'package:clock_learning/widgets/parental_gate.dart';

enum LevelSelectMode { game, reading }

/// レベル選択画面
/// かんたん（Easy）は無料・ふつう（Normal）・むずかしい（Hard）はプレミアム限定
class LevelSelectScreen extends StatelessWidget {
  final LevelSelectMode mode;

  const LevelSelectScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context) {
    final isReading = mode == LevelSelectMode.reading;
    final title = isReading ? 'とけいをよむ' : 'とけいをあわせる';
    final isPremium = context.watch<SubscriptionService>().isPremium;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: ContentWidth(
        fillHeight: true,
        child: SingleChildScrollView(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 40),
                  const Text(
                    'どのレベルにする？',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 40),
                  // かんたん（無料）
                  _LevelCard(
                    level: Level.easy,
                    color: const Color(0xFF1E88E5),
                    levelName: 'かんたん',
                    description: isReading ? '◯じをよむ' : '◯じをあわせる',
                    isLocked: false,
                    onTap: () => _navigate(context, Level.easy, isReading),
                  ),
                  const SizedBox(height: 20),
                  // ふつう（プレミアム）
                  _LevelCard(
                    level: Level.normal,
                    color: const Color(0xFFE65100),
                    levelName: 'ふつう',
                    description: isReading
                        ? '◯じ◯ふんをよむ\n（5ふんごと）'
                        : '◯じ◯ふんをあわせる\n（5ふんごと）',
                    isLocked: !isPremium,
                    onTap: isPremium
                        ? () => _navigate(context, Level.normal, isReading)
                        : () => _showPaywall(context),
                  ),
                  const SizedBox(height: 20),
                  // むずかしい（プレミアム）
                  _LevelCard(
                    level: Level.hard,
                    color: const Color(0xFFC62828),
                    levelName: 'むずかしい',
                    description: isReading
                        ? '◯じ◯ふんをよむ\n（1ぷんごと）'
                        : '◯じ◯ふんをあわせる\n（1ぷんごと）',
                    isLocked: !isPremium,
                    onTap: isPremium
                        ? () => _navigate(context, Level.hard, isReading)
                        : () => _showPaywall(context),
                  ),
                  const SizedBox(height: 40),
                  // プレミアム案内（未加入の場合）
                  if (!isPremium) _PremiumBanner(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, Level level, bool isReading) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => isReading
            ? ClockReadingScreen(level: level)
            : GameScreen(level: level),
      ),
    );
  }

  /// プレミアム限定レベルは、案内モーダルを出すだけにする。
  ///
  /// 課金画面へ進める導線ではないため、ペアレンタルゲートは通さない。
  /// 課金画面へ入る導線（下のバナー・設定画面）には従来どおりゲートがある。
  void _showPaywall(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => const _PremiumInfoDialog(),
    );
  }
}

/// プレミアム限定レベルの案内モーダル（説明と「とじる」のみ）
class _PremiumInfoDialog extends StatelessWidget {
  const _PremiumInfoDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.lock, size: 40, color: Color(0xFF1565C0)),
      title: const Text(
        'プレミアムプランで あそべるよ',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
      ),
      content: const Text(
        'この レベルは プレミアムプランに とうろくすると あそべるよ。\n'
        'おうちの ひとに おねがいしてね。',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text('とじる', style: TextStyle(fontSize: 18)),
          ),
        ),
      ],
    );
  }
}

/// レベルカードウィジェット
class _LevelCard extends StatelessWidget {
  final Level level;
  final Color color;
  final String levelName;
  final String description;
  final bool isLocked;
  final VoidCallback onTap;

  const _LevelCard({
    required this.level,
    required this.color,
    required this.levelName,
    required this.description,
    required this.isLocked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isLocked ? 0.75 : 1.0,
        child: Container(
          width: double.infinity,
          height: 120,
          decoration: BoxDecoration(
            color: isLocked ? Colors.grey[400] : color,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: (isLocked ? Colors.grey : color).withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Stack(
            children: [
              // メインコンテンツ
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            levelName,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            description,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 鍵アイコン or 矢印
                    if (isLocked)
                      const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock, color: Colors.white, size: 32),
                          SizedBox(height: 4),
                          Text(
                            'プレミアム',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      )
                    else
                      const Icon(
                        Icons.play_circle_filled,
                        color: Colors.white70,
                        size: 40,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// プレミアム案内バナー
class _PremiumBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => ParentalGate.guard(
        context,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PaywallScreen()),
        ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          children: [
            Icon(Icons.stars, color: Colors.amber, size: 32),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'プレミアムプランでもっとたのしもう！',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'ふつう・むずかしいレベルがかいきんされます',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
