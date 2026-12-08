import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myfirstapp/game/flappy_game_controller.dart';
import 'package:myfirstapp/game/game_models.dart';
import 'package:myfirstapp/game/game_screen.dart';
import 'package:myfirstapp/game/high_score_storage.dart';
import 'package:myfirstapp/main.dart';

void main() {
  testWidgets('FlappyBirdApp starts on Ready overlay and begins on tap', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FlappyBirdApp());
    await tester.pump();

    expect(find.text('FLAPPY BIRD'), findsWidgets);
    expect(find.text('TAP TO FLAP'), findsOneWidget);

    // Tap the playfield to start playing.
    await tester.tapAt(const Offset(200, 300));
    await tester.pump();

    expect(find.text('FLAPPY BIRD'), findsNothing);
    expect(find.text('0'), findsWidgets);
    expect(find.byTooltip('Pause game'), findsOneWidget);
  });

  testWidgets('Pause overlay allows resuming and restarting', (
    WidgetTester tester,
  ) async {
    final controller = FlappyGameController(
      random: math.Random(1),
      storage: InMemoryHighScoreStorage(),
    );

    await tester.pumpWidget(
      MaterialApp(home: GameScreen(controller: controller)),
    );

    // Start playing
    await tester.tapAt(const Offset(200, 300));
    await tester.pump();
    expect(controller.phase, GamePhase.playing);

    // Tap Pause
    await tester.tap(find.byTooltip('Pause game'));
    await tester.pump();
    expect(controller.phase, GamePhase.paused);
    expect(find.text('PAUSED'), findsWidgets);
    expect(find.text('RESUME'), findsOneWidget);

    // Tap Resume
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    expect(controller.phase, GamePhase.playing);
    expect(find.text('PAUSED'), findsNothing);
  });

  testWidgets('Game Over overlay renders score and Play Again button', (
    WidgetTester tester,
  ) async {
    final controller = FlappyGameController(
      random: math.Random(1),
      storage: InMemoryHighScoreStorage(5),
    );

    await tester.pumpWidget(
      MaterialApp(home: GameScreen(controller: controller)),
    );
    await tester.pump();

    controller.flap();
    // Simulate falling to the ground.
    for (var i = 0; i < 180; i++) {
      controller.update(1 / 60);
      if (controller.phase == GamePhase.gameOver) break;
    }
    await tester.pump();

    expect(find.text('GAME OVER'), findsWidgets);
    expect(find.text('PLAY AGAIN'), findsOneWidget);

    await tester.tap(find.text('PLAY AGAIN'));
    await tester.pump();
    expect(controller.phase, GamePhase.ready);
    expect(find.text('FLAPPY BIRD'), findsWidgets);
  });
}
