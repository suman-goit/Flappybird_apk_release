class GameConfig {
  const GameConfig._();

  // Logical coordinate system height. Width scales with screen aspect ratio.
  static const double logicalHeight = 800.0;
  static const double groundHeight = 124.0;
  static const double playableHeight = logicalHeight - groundHeight;
  static const double minLogicalWidth = 300.0;

  // Bird physics & dimensions
  static const double birdVisualRadius = 20.0;
  static const double birdHitboxRadius = 15.0;
  static const double gravity = 600.0;
  static const double flapVelocity = -300.0;
  static const double maxFallSpeed = 400.0;
  static const double readyHoverAmplitude = 10.0;
  static const double readyHoverSpeed = 4.2;

  // Bird rotation smoothing
  static const double minBirdAngle = -0.42;
  static const double maxBirdAngle = 1.32;
  static const double birdTiltUpSpeed = 16.0;
  static const double birdTiltDownSpeed = 8.0;

  // Pipe dimensions & spawning
  static const double pipeWidth = 68.0;
  static const double pipeCapHeight = 26.0;
  static const double pipeCapOverhang = 5.0;
  static const double basePipeSpeed = 160.0;
  static const double maxPipeSpeed = 215.0;
  static const double basePipeGap = 192.0;
  static const double minPipeGap = 156.0;
  static const double pipeSpacing = 245.0;
  static const double firstPipeSpawnOffset = 150.0;
  static const double maxPipeStepY = 170.0;
  static const double minPipeMargin = 84.0;

  // Timing
  static const double maxDeltaTime = 0.05;
  static const double gameOverTapCooldown = 0.35;
  static const double crashFlashDuration = 0.22;
}
