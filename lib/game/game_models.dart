enum GamePhase {
  ready,
  playing,
  paused,
  dying,
  gameOver,
}

enum Medal {
  none,
  bronze,
  silver,
  gold,
  platinum;

  static Medal fromScore(int score) {
    if (score >= 40) return Medal.platinum;
    if (score >= 30) return Medal.gold;
    if (score >= 20) return Medal.silver;
    if (score >= 10) return Medal.bronze;
    return Medal.none;
  }

  String get label {
    return switch (this) {
      Medal.none => 'NONE',
      Medal.bronze => 'BRONZE',
      Medal.silver => 'SILVER',
      Medal.gold => 'GOLD',
      Medal.platinum => 'PLATINUM',
    };
  }
}

class PipePair {
  PipePair({
    required this.x,
    required this.gapCenterY,
    required this.gapHeight,
    required this.width,
    this.scored = false,
  });

  double x;
  final double gapCenterY;
  final double gapHeight;
  final double width;
  bool scored;

  double get right => x + width;
  double get centerX => x + width / 2;
  double get topPipeBottom => gapCenterY - gapHeight / 2;
  double get bottomPipeTop => gapCenterY + gapHeight / 2;
}

class CloudSprite {
  CloudSprite({
    required this.x,
    required this.y,
    required this.scale,
    required this.speedFactor,
  });

  double x;
  final double y;
  final double scale;
  final double speedFactor;
}
