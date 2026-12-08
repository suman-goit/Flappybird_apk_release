import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'game_config.dart';
import 'game_models.dart';
import 'high_score_storage.dart';

class FlappyGameController extends ChangeNotifier {
  FlappyGameController({
    math.Random? random,
    HighScoreStorage? storage,
    this.onFlap,
    this.onScore,
    this.onCrash,
  })  : _random = random ?? math.Random(),
        _storage = storage ?? MethodChannelHighScoreStorage() {
    _initClouds();
    _resetBirdToReady();
    _loadBestScore();
  }

  final math.Random _random;
  final HighScoreStorage _storage;

  final VoidCallback? onFlap;
  final VoidCallback? onScore;
  final VoidCallback? onCrash;

  double _logicalWidth = 420.0;
  double get logicalWidth => _logicalWidth;
  double get logicalHeight => GameConfig.logicalHeight;
  double get birdX => math.min(_logicalWidth * 0.28, 165.0);

  GamePhase _phase = GamePhase.ready;
  GamePhase get phase => _phase;

  int _score = 0;
  int get score => _score;

  int _bestScore = 0;
  int get bestScore => _bestScore;

  bool _isNewBest = false;
  bool get isNewBest => _isNewBest;

  bool _hapticsEnabled = true;
  bool get hapticsEnabled => _hapticsEnabled;

  double _birdY = GameConfig.playableHeight * 0.44;
  double get birdY => _birdY;

  double _birdVelocity = 0.0;
  double get birdVelocity => _birdVelocity;

  double _birdAngle = 0.0;
  double get birdAngle => _birdAngle;

  double _elapsedTime = 0.0;
  double _wingPhase = 0.0;
  double get wingPhase => _wingPhase;

  double _groundOffset = 0.0;
  double get groundOffset => _groundOffset;

  double _cityOffset = 0.0;
  double get cityOffset => _cityOffset;

  double _flashRemaining = 0.0;
  double get flashOpacity =>
      (_flashRemaining / GameConfig.crashFlashDuration).clamp(0.0, 1.0) * 0.75;

  double _shakeRemaining = 0.0;
  double get shakeOffsetX => _shakeRemaining > 0
      ? math.sin(_shakeRemaining * 95.0) * 8.0 * (_shakeRemaining / 0.25)
      : 0.0;
  double get shakeOffsetY => _shakeRemaining > 0
      ? math.cos(_shakeRemaining * 80.0) * 6.0 * (_shakeRemaining / 0.25)
      : 0.0;

  double _gameOverElapsed = 0.0;
  bool get canTapToRestart =>
      _phase == GamePhase.gameOver &&
      _gameOverElapsed >= GameConfig.gameOverTapCooldown;

  final List<PipePair> _pipes = [];
  List<PipePair> get pipes => List.unmodifiable(_pipes);

  final List<CloudSprite> _clouds = [];
  List<CloudSprite> get clouds => List.unmodifiable(_clouds);

  double _lastGapCenterY = GameConfig.playableHeight * 0.44;

  double get currentPipeSpeed => math.min(
        GameConfig.basePipeSpeed + _score * 1.1,
        GameConfig.maxPipeSpeed,
      );

  double get currentPipeGap => math.max(
        GameConfig.basePipeGap - _score * 0.5,
        GameConfig.minPipeGap,
      );

  Future<void> _loadBestScore() async {
    final loaded = await _storage.loadBestScore();
    if (loaded > _bestScore) {
      _bestScore = loaded;
      notifyListeners();
    }
  }

  void toggleHaptics() {
    _hapticsEnabled = !_hapticsEnabled;
    notifyListeners();
  }

  void setViewportSize(Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final aspectRatio = size.width / size.height;
    final nextWidth = math.max(
      GameConfig.logicalHeight * aspectRatio,
      GameConfig.minLogicalWidth,
    );
    if ((nextWidth - _logicalWidth).abs() > 0.5) {
      _logicalWidth = nextWidth;
      notifyListeners();
    }
  }

  void _initClouds() {
    _clouds
      ..clear()
      ..addAll([
        CloudSprite(x: 40, y: 110, scale: 1.0, speedFactor: 0.14),
        CloudSprite(x: 195, y: 76, scale: 0.78, speedFactor: 0.10),
        CloudSprite(x: 340, y: 148, scale: 1.15, speedFactor: 0.17),
        CloudSprite(x: 500, y: 95, scale: 0.88, speedFactor: 0.12),
      ]);
  }

  void _resetBirdToReady() {
    _birdY = GameConfig.playableHeight * 0.44;
    _birdVelocity = 0.0;
    _birdAngle = 0.0;
    _pipes.clear();
    _score = 0;
    _isNewBest = false;
    _flashRemaining = 0.0;
    _shakeRemaining = 0.0;
    _gameOverElapsed = 0.0;
    _lastGapCenterY = GameConfig.playableHeight * 0.44;
  }

  void flap() {
    switch (_phase) {
      case GamePhase.ready:
        _phase = GamePhase.playing;
        _birdVelocity = GameConfig.flapVelocity;
        _spawnPipe(
          startX: _logicalWidth + GameConfig.firstPipeSpawnOffset,
          isFirstPipe: true,
        );
        onFlap?.call();
        notifyListeners();
      case GamePhase.playing:
        _birdVelocity = GameConfig.flapVelocity;
        onFlap?.call();
        notifyListeners();
      case GamePhase.paused:
        _phase = GamePhase.playing;
        _birdVelocity = GameConfig.flapVelocity;
        onFlap?.call();
        notifyListeners();
      case GamePhase.dying:
        break;
      case GamePhase.gameOver:
        if (canTapToRestart) {
          restart();
        }
    }
  }

  void pause() {
    if (_phase == GamePhase.playing) {
      _phase = GamePhase.paused;
      notifyListeners();
    }
  }

  void resume() {
    if (_phase == GamePhase.paused) {
      _phase = GamePhase.playing;
      notifyListeners();
    }
  }

  void togglePause() {
    if (_phase == GamePhase.playing) {
      pause();
    } else if (_phase == GamePhase.paused) {
      resume();
    }
  }

  void restart() {
    _phase = GamePhase.ready;
    _resetBirdToReady();
    notifyListeners();
  }

  void update(double rawDt) {
    if (rawDt <= 0) return;
    final dt = rawDt.clamp(0.0, GameConfig.maxDeltaTime);

    _elapsedTime += dt;

    if (_flashRemaining > 0) {
      _flashRemaining = math.max(0.0, _flashRemaining - dt);
    }
    if (_shakeRemaining > 0) {
      _shakeRemaining = math.max(0.0, _shakeRemaining - dt);
    }

    switch (_phase) {
      case GamePhase.ready:
        _updateBackground(dt, GameConfig.basePipeSpeed * 0.72);
        _birdY = GameConfig.playableHeight * 0.44 +
            math.sin(_elapsedTime * GameConfig.readyHoverSpeed) *
                GameConfig.readyHoverAmplitude;
        _birdAngle = 0.0;
        _wingPhase += dt * 10.0;
      case GamePhase.playing:
        final speed = currentPipeSpeed;
        _updateBackground(dt, speed);
        _updateBirdPhysics(dt);
        _updatePipes(dt, speed);
        _checkCollisions();
        _wingPhase += dt * (_birdVelocity < 0 ? 18.0 : 10.0);
      case GamePhase.paused:
        break;
      case GamePhase.dying:
        _updateDyingBird(dt);
      case GamePhase.gameOver:
        _gameOverElapsed += dt;
    }

    notifyListeners();
  }

  void _updateBackground(double dt, double speed) {
    _groundOffset = (_groundOffset + speed * dt) % 48.0;
    _cityOffset = (_cityOffset + speed * 0.22 * dt) % 240.0;
    for (final cloud in _clouds) {
      cloud.x -= speed * cloud.speedFactor * dt;
      if (cloud.x < -110.0) {
        cloud.x = _logicalWidth + 80.0 + _random.nextDouble() * 60.0;
      }
    }
  }

  void _updateBirdPhysics(double dt) {
    final prevVelocity = _birdVelocity;
    _birdVelocity = math.min(
      _birdVelocity + GameConfig.gravity * dt,
      GameConfig.maxFallSpeed,
    );
    _birdY += (prevVelocity + _birdVelocity) * 0.5 * dt;

    if (_birdY < GameConfig.birdVisualRadius) {
      _birdY = GameConfig.birdVisualRadius;
      if (_birdVelocity < 0) {
        _birdVelocity = 0.0;
      }
    }

    _updateBirdRotation(dt);
  }

  void _updateBirdRotation(double dt) {
    final targetAngle = _computeTargetAngle(_birdVelocity);
    final smoothingSpeed = targetAngle < _birdAngle
        ? GameConfig.birdTiltUpSpeed
        : GameConfig.birdTiltDownSpeed;
    final t = 1.0 - math.exp(-smoothingSpeed * dt);
    _birdAngle += (targetAngle - _birdAngle) * t;
  }

  double _computeTargetAngle(double velocity) {
    if (velocity <= 60.0) {
      return GameConfig.minBirdAngle;
    }
    final linear = ((velocity - 60.0) / (GameConfig.maxFallSpeed - 60.0))
        .clamp(0.0, 1.0);
    // Ease-in curve keeps the bird level near the jump apex before tipping down.
    final eased = linear * linear;
    return GameConfig.minBirdAngle +
        eased * (GameConfig.maxBirdAngle - GameConfig.minBirdAngle);
  }

  void _updatePipes(double dt, double speed) {
    for (final pipe in _pipes) {
      pipe.x -= speed * dt;
      if (!pipe.scored && pipe.centerX < birdX) {
        pipe.scored = true;
        _score++;
        if (_score > _bestScore) {
          _bestScore = _score;
          _isNewBest = true;
          _storage.saveBestScore(_bestScore);
        }
        onScore?.call();
      }
    }

    _pipes.removeWhere((pipe) => pipe.right < -24.0);

    if (_pipes.isEmpty) {
      _spawnPipe(startX: _logicalWidth + 40.0);
    } else {
      final rightmost = _pipes.last;
      if (rightmost.x <= _logicalWidth - GameConfig.pipeSpacing) {
        _spawnPipe(startX: rightmost.x + GameConfig.pipeSpacing);
      }
    }
  }

  void _spawnPipe({required double startX, bool isFirstPipe = false}) {
    final gap = currentPipeGap;
    final minCenter = GameConfig.minPipeMargin + gap / 2;
    final maxCenter = GameConfig.playableHeight - GameConfig.minPipeMargin - gap / 2;

    final maxStep = isFirstPipe ? 90.0 : GameConfig.maxPipeStepY;
    final low = math.max(minCenter, _lastGapCenterY - maxStep);
    final high = math.min(maxCenter, _lastGapCenterY + maxStep);

    final nextCenterY = low + _random.nextDouble() * math.max(1.0, high - low);
    _lastGapCenterY = nextCenterY;

    _pipes.add(
      PipePair(
        x: startX,
        gapCenterY: nextCenterY,
        gapHeight: gap,
        width: GameConfig.pipeWidth,
      ),
    );
  }

  void _checkCollisions() {
    final groundLimit = GameConfig.playableHeight - GameConfig.birdHitboxRadius;
    if (_birdY >= groundLimit) {
      _birdY = groundLimit;
      _triggerCrash(toGameOverDirectly: true);
      return;
    }

    final bx = birdX;
    final by = _birdY;
    const br = GameConfig.birdHitboxRadius;

    for (final pipe in _pipes) {
      if (pipe.right < bx - br || pipe.x > bx + br) {
        continue;
      }

      final hitTop = _circleIntersectsRect(
        cx: bx,
        cy: by,
        radius: br,
        left: pipe.x,
        top: -200.0,
        right: pipe.right,
        bottom: pipe.topPipeBottom,
      );

      final hitBottom = _circleIntersectsRect(
        cx: bx,
        cy: by,
        radius: br,
        left: pipe.x,
        top: pipe.bottomPipeTop,
        right: pipe.right,
        bottom: GameConfig.playableHeight,
      );

      if (hitTop || hitBottom) {
        _triggerCrash(toGameOverDirectly: false);
        return;
      }
    }
  }

  void _triggerCrash({required bool toGameOverDirectly}) {
    _flashRemaining = GameConfig.crashFlashDuration;
    _shakeRemaining = 0.25;
    _gameOverElapsed = 0.0;
    if (_score > _bestScore) {
      _bestScore = _score;
      _isNewBest = true;
    }
    _storage.saveBestScore(_bestScore);
    onCrash?.call();

    if (toGameOverDirectly) {
      _phase = GamePhase.gameOver;
    } else {
      _birdVelocity = math.max(_birdVelocity, 60.0);
      _phase = GamePhase.dying;
    }
  }

  void _updateDyingBird(double dt) {
    final prevVelocity = _birdVelocity;
    _birdVelocity = math.min(
      _birdVelocity + GameConfig.gravity * 1.35 * dt,
      GameConfig.maxFallSpeed * 1.25,
    );
    _birdY += (prevVelocity + _birdVelocity) * 0.5 * dt;
    final t = 1.0 - math.exp(-8.0 * dt);
    _birdAngle += (1.48 - _birdAngle) * t;

    final groundLimit = GameConfig.playableHeight - GameConfig.birdHitboxRadius;
    if (_birdY >= groundLimit) {
      _birdY = groundLimit;
      _phase = GamePhase.gameOver;
      _gameOverElapsed = 0.0;
    }
  }

  static bool _circleIntersectsRect({
    required double cx,
    required double cy,
    required double radius,
    required double left,
    required double top,
    required double right,
    required double bottom,
  }) {
    final closestX = cx.clamp(left, right);
    final closestY = cy.clamp(top, bottom);
    final dx = cx - closestX;
    final dy = cy - closestY;
    return dx * dx + dy * dy <= radius * radius;
  }
}
