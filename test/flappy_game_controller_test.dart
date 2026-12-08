import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:myfirstapp/game/flappy_game_controller.dart';
import 'package:myfirstapp/game/game_config.dart';
import 'package:myfirstapp/game/game_models.dart';
import 'package:myfirstapp/game/high_score_storage.dart';

void main() {
  group('FlappyGameController', () {
    test('initializes in ready phase and loads best score', () async {
      final storage = InMemoryHighScoreStorage(7);
      final controller = FlappyGameController(
        random: math.Random(42),
        storage: storage,
      );

      // Allow async _loadBestScore to complete.
      await Future<void>.delayed(Duration.zero);

      expect(controller.phase, GamePhase.ready);
      expect(controller.score, 0);
      expect(controller.bestScore, 7);
      expect(controller.pipes, isEmpty);
    });

    test('flap starts playing, applies upward velocity, and spawns a pipe', () {
      var flapped = false;
      final controller = FlappyGameController(
        random: math.Random(1),
        storage: InMemoryHighScoreStorage(),
        onFlap: () => flapped = true,
      );
      controller.setViewportSize(const Size(400, 800));

      controller.flap();

      expect(flapped, isTrue);
      expect(controller.phase, GamePhase.playing);
      expect(controller.birdVelocity, GameConfig.flapVelocity);
      expect(controller.pipes, hasLength(1));
    });

    test('gravity pulls bird down to ground and triggers gameOver', () {
      var crashed = false;
      final controller = FlappyGameController(
        random: math.Random(1),
        storage: InMemoryHighScoreStorage(),
        onCrash: () => crashed = true,
      );
      controller.setViewportSize(const Size(400, 800));

      controller.flap();
      // Step simulation forward without further flaps until ground impact.
      for (var i = 0; i < 180; i++) {
        controller.update(1 / 60);
        if (controller.phase == GamePhase.gameOver) break;
      }

      expect(crashed, isTrue);
      expect(controller.phase, GamePhase.gameOver);
      expect(
        controller.birdY,
        closeTo(GameConfig.playableHeight - GameConfig.birdHitboxRadius, 0.01),
      );
    });

    test('falling speed is capped at terminal velocity and frame-rate independent', () {
      final controller60 = FlappyGameController(
        random: math.Random(1),
        storage: InMemoryHighScoreStorage(),
      )..setViewportSize(const Size(400, 800));
      final controller120 = FlappyGameController(
        random: math.Random(1),
        storage: InMemoryHighScoreStorage(),
      )..setViewportSize(const Size(400, 800));

      controller60.flap();
      controller120.flap();

      // Simulate 0.6s at 60fps vs 120fps.
      for (var i = 0; i < 36; i++) {
        controller60.update(1 / 60);
      }
      for (var i = 0; i < 72; i++) {
        controller120.update(1 / 120);
      }

      expect(controller60.birdY, closeTo(controller120.birdY, 0.05));
      expect(controller60.birdVelocity, closeTo(controller120.birdVelocity, 0.05));
      expect(controller60.birdAngle, closeTo(controller120.birdAngle, 0.02));

      // Continue falling until terminal velocity is reached (before hitting ground).
      for (var i = 0; i < 45; i++) {
        controller60.update(1 / 60);
      }
      expect(controller60.birdVelocity, lessThanOrEqualTo(GameConfig.maxFallSpeed));
    });

    test('passing a pipe increments score and persists bestScore', () async {
      final storage = InMemoryHighScoreStorage(0);
      var scoredCount = 0;
      final controller = FlappyGameController(
        random: math.Random(3),
        storage: storage,
        onScore: () => scoredCount++,
      );
      controller.setViewportSize(const Size(400, 800));

      controller.flap();
      final firstPipe = controller.pipes.first;

      // Move bird safely to the pipe gap center and advance until pipe passes birdX.
      var steps = 0;
      while (firstPipe.centerX >= controller.birdX && steps < 360) {
        // Keep bird aligned with the gap center so it flies straight through.
        if (controller.birdY > firstPipe.gapCenterY + 25) {
          controller.flap();
        }
        controller.update(1 / 60);
        steps++;
      }

      expect(controller.phase, GamePhase.playing);
      expect(controller.score, greaterThanOrEqualTo(1));
      expect(scoredCount, greaterThanOrEqualTo(1));
      expect(controller.bestScore, controller.score);
      expect(controller.isNewBest, isTrue);
      expect(await storage.loadBestScore(), controller.score);
    });

    test('pause, resume, and restart work as expected', () {
      final controller = FlappyGameController(
        random: math.Random(2),
        storage: InMemoryHighScoreStorage(),
      );
      controller.setViewportSize(const Size(400, 800));

      controller.flap();
      expect(controller.phase, GamePhase.playing);

      controller.pause();
      expect(controller.phase, GamePhase.paused);

      final frozenY = controller.birdY;
      controller.update(0.1);
      expect(controller.birdY, frozenY);

      controller.resume();
      expect(controller.phase, GamePhase.playing);

      controller.restart();
      expect(controller.phase, GamePhase.ready);
      expect(controller.score, 0);
      expect(controller.pipes, isEmpty);
    });
  });

  group('Medal', () {
    test('assigns correct medal tiers', () {
      expect(Medal.fromScore(0), Medal.none);
      expect(Medal.fromScore(9), Medal.none);
      expect(Medal.fromScore(10), Medal.bronze);
      expect(Medal.fromScore(20), Medal.silver);
      expect(Medal.fromScore(30), Medal.gold);
      expect(Medal.fromScore(40), Medal.platinum);
    });
  });
}
