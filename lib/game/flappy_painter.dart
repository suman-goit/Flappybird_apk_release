import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'flappy_game_controller.dart';
import 'game_config.dart';
import 'game_models.dart';

class FlappyPainter extends CustomPainter {
  FlappyPainter({required this.controller}) : super(repaint: controller);

  final FlappyGameController controller;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final scale = size.height / GameConfig.logicalHeight;
    final logicalWidth = size.width / scale;

    canvas.save();
    canvas.scale(scale, scale);
    canvas.translate(controller.shakeOffsetX, controller.shakeOffsetY);

    _drawSky(canvas, logicalWidth);
    _drawClouds(canvas);
    _drawCitySkyline(canvas, logicalWidth);
    _drawBushes(canvas, logicalWidth);
    _drawPipes(canvas);
    _drawGround(canvas, logicalWidth);
    _drawBird(canvas);

    if (controller.flashOpacity > 0) {
      canvas.drawRect(
        Rect.fromLTWH(-20, -20, logicalWidth + 40, GameConfig.logicalHeight + 40),
        Paint()..color = Colors.white.withValues(alpha: controller.flashOpacity),
      );
    }

    canvas.restore();
  }

  void _drawSky(Canvas canvas, double width) {
    final skyRect = Rect.fromLTWH(0, 0, width, GameConfig.playableHeight);
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF4EC0CA),
          Color(0xFF70D6DF),
          Color(0xFFB5EEF3),
        ],
        stops: [0.0, 0.65, 1.0],
      ).createShader(skyRect);
    canvas.drawRect(skyRect, skyPaint);
  }

  void _drawClouds(Canvas canvas) {
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.90);
    final shadowPaint = Paint()
      ..color = const Color(0xFFD8F3F7).withValues(alpha: 0.9);

    for (final cloud in controller.clouds) {
      canvas.save();
      canvas.translate(cloud.x, cloud.y);
      canvas.scale(cloud.scale, cloud.scale);

      // Base shadow
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-44, 6, 88, 22),
          const Radius.circular(11),
        ),
        shadowPaint,
      );

      // Puffs
      canvas.drawCircle(const Offset(-22, 6), 16, cloudPaint);
      canvas.drawCircle(const Offset(0, -4), 22, cloudPaint);
      canvas.drawCircle(const Offset(24, 5), 17, cloudPaint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-38, 2, 76, 22),
          const Radius.circular(11),
        ),
        cloudPaint,
      );

      canvas.restore();
    }
  }

  void _drawCitySkyline(Canvas canvas, double width) {
    const patternWidth = 240.0;
    final baseY = GameConfig.playableHeight;
    final buildingPaint = Paint()..color = const Color(0xFFA0DFE4);
    final windowPaint = Paint()..color = const Color(0xFFC7F1F4);

    final startX = -controller.cityOffset;
    for (double x = startX; x < width + patternWidth; x += patternWidth) {
      final buildings = [
        Rect.fromLTWH(x + 6, baseY - 115, 36, 115),
        Rect.fromLTWH(x + 48, baseY - 150, 44, 150),
        Rect.fromLTWH(x + 98, baseY - 96, 34, 96),
        Rect.fromLTWH(x + 138, baseY - 135, 48, 135),
        Rect.fromLTWH(x + 192, baseY - 108, 40, 108),
      ];

      for (final rect in buildings) {
        canvas.drawRect(rect, buildingPaint);
        for (double wy = rect.top + 12; wy < baseY - 38; wy += 18) {
          for (double wx = rect.left + 7; wx < rect.right - 10; wx += 13) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, 7, 10), windowPaint);
          }
        }
      }
    }
  }

  void _drawBushes(Canvas canvas, double width) {
    const patternWidth = 160.0;
    final baseY = GameConfig.playableHeight;
    final backBushPaint = Paint()..color = const Color(0xFF7FD977);
    final frontBushPaint = Paint()..color = const Color(0xFF66C45E);

    final startX = -(controller.cityOffset * 1.45) % patternWidth;
    for (double x = startX - patternWidth;
        x < width + patternWidth;
        x += patternWidth) {
      canvas.drawCircle(Offset(x + 30, baseY - 16), 28, backBushPaint);
      canvas.drawCircle(Offset(x + 66, baseY - 22), 34, backBushPaint);
      canvas.drawCircle(Offset(x + 104, baseY - 15), 26, backBushPaint);
      canvas.drawCircle(Offset(x + 138, baseY - 20), 30, backBushPaint);

      canvas.drawCircle(Offset(x + 16, baseY - 6), 20, frontBushPaint);
      canvas.drawCircle(Offset(x + 48, baseY - 10), 24, frontBushPaint);
      canvas.drawCircle(Offset(x + 86, baseY - 8), 22, frontBushPaint);
      canvas.drawCircle(Offset(x + 124, baseY - 11), 25, frontBushPaint);
    }
  }

  void _drawPipes(Canvas canvas) {
    final bodyPaint = Paint()..color = const Color(0xFF73BF2E);
    final highlightPaint = Paint()..color = const Color(0xFF9CE659);
    final brightStripPaint = Paint()..color = const Color(0xFFC3F584);
    final shadowPaint = Paint()..color = const Color(0xFF558C22);
    final outlinePaint = Paint()
      ..color = const Color(0xFF2B3A18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round;

    for (final pipe in controller.pipes) {
      _drawSinglePipe(
        canvas: canvas,
        x: pipe.x,
        width: pipe.width,
        top: -20.0,
        bottom: pipe.topPipeBottom,
        capAtBottom: true,
        bodyPaint: bodyPaint,
        highlightPaint: highlightPaint,
        brightStripPaint: brightStripPaint,
        shadowPaint: shadowPaint,
        outlinePaint: outlinePaint,
      );

      _drawSinglePipe(
        canvas: canvas,
        x: pipe.x,
        width: pipe.width,
        top: pipe.bottomPipeTop,
        bottom: GameConfig.playableHeight + 2.0,
        capAtBottom: false,
        bodyPaint: bodyPaint,
        highlightPaint: highlightPaint,
        brightStripPaint: brightStripPaint,
        shadowPaint: shadowPaint,
        outlinePaint: outlinePaint,
      );
    }
  }

  void _drawSinglePipe({
    required Canvas canvas,
    required double x,
    required double width,
    required double top,
    required double bottom,
    required bool capAtBottom,
    required Paint bodyPaint,
    required Paint highlightPaint,
    required Paint brightStripPaint,
    required Paint shadowPaint,
    required Paint outlinePaint,
  }) {
    final height = bottom - top;
    if (height <= 0) return;

    const capH = GameConfig.pipeCapHeight;
    const overhang = GameConfig.pipeCapOverhang;

    final shaftRect = capAtBottom
        ? Rect.fromLTRB(x, top, x + width, bottom - capH)
        : Rect.fromLTRB(x, top + capH, x + width, bottom);

    if (shaftRect.height > 0) {
      canvas.drawRect(shaftRect, bodyPaint);
      canvas.drawRect(
        Rect.fromLTRB(shaftRect.left + 4, shaftRect.top, shaftRect.left + 16, shaftRect.bottom),
        highlightPaint,
      );
      canvas.drawRect(
        Rect.fromLTRB(shaftRect.left + 7, shaftRect.top, shaftRect.left + 11, shaftRect.bottom),
        brightStripPaint,
      );
      canvas.drawRect(
        Rect.fromLTRB(shaftRect.right - 14, shaftRect.top, shaftRect.right, shaftRect.bottom),
        shadowPaint,
      );
      canvas.drawRect(shaftRect, outlinePaint);
    }

    final capRect = capAtBottom
        ? Rect.fromLTRB(x - overhang, bottom - capH, x + width + overhang, bottom)
        : Rect.fromLTRB(x - overhang, top, x + width + overhang, top + capH);

    final capRRect = RRect.fromRectAndRadius(capRect, const Radius.circular(3));
    canvas.drawRRect(capRRect, bodyPaint);
    canvas.drawRect(
      Rect.fromLTRB(capRect.left + 5, capRect.top + 2, capRect.left + 18, capRect.bottom - 2),
      highlightPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(capRect.left + 8, capRect.top + 2, capRect.left + 12, capRect.bottom - 2),
      brightStripPaint,
    );
    canvas.drawRect(
      Rect.fromLTRB(capRect.right - 15, capRect.top + 2, capRect.right - 1, capRect.bottom - 2),
      shadowPaint,
    );
    canvas.drawRRect(capRRect, outlinePaint);
  }

  void _drawGround(Canvas canvas, double width) {
    final top = GameConfig.playableHeight;
    const grassH = 22.0;

    // Dirt base
    canvas.drawRect(
      Rect.fromLTWH(0, top, width, GameConfig.groundHeight),
      Paint()..color = const Color(0xFFDED895),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, top + grassH, width, 10),
      Paint()..color = const Color(0xFFCBBF6E),
    );

    // Grass strip
    canvas.drawRect(
      Rect.fromLTWH(0, top, width, grassH),
      Paint()..color = const Color(0xFF73BF2E),
    );

    // Diagonal scrolling stripes on grass
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, top, width, grassH));
    final stripePaint = Paint()..color = const Color(0xFF9CE659);
    const step = 24.0;
    final offset = controller.groundOffset % step;
    for (double x = -offset - step; x < width + step; x += step) {
      final path = Path()
        ..moveTo(x, top + grassH)
        ..lineTo(x + 12, top)
        ..lineTo(x + 22, top)
        ..lineTo(x + 10, top + grassH)
        ..close();
      canvas.drawPath(path, stripePaint);
    }
    canvas.restore();

    // Ground borders
    final borderPaint = Paint()
      ..color = const Color(0xFF2B3A18)
      ..strokeWidth = 3.0;
    canvas.drawLine(Offset(0, top), Offset(width, top), borderPaint);
    canvas.drawLine(
      Offset(0, top + grassH),
      Offset(width, top + grassH),
      Paint()
        ..color = const Color(0xFF558C22)
        ..strokeWidth = 2.5,
    );
  }

  void _drawBird(Canvas canvas) {
    canvas.save();
    canvas.translate(controller.birdX, controller.birdY);
    canvas.rotate(controller.birdAngle);

    final outlinePaint = Paint()
      ..color = const Color(0xFF2B2B2B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    // Body shadow/base
    const bodyRect = Rect.fromLTWH(-22, -16, 42, 32);
    canvas.drawOval(bodyRect, Paint()..color = const Color(0xFFF7C927));

    // Belly warm shade
    canvas.save();
    canvas.clipPath(Path()..addOval(bodyRect));
    canvas.drawOval(
      const Rect.fromLTWH(-20, 4, 38, 16),
      Paint()..color = const Color(0xFFE59B1A),
    );
    // Top highlight
    canvas.drawOval(
      const Rect.fromLTWH(-15, -14, 24, 10),
      Paint()..color = const Color(0xFFFFE57F),
    );
    canvas.restore();

    // Body outline
    canvas.drawOval(bodyRect, outlinePaint);

    // Eye
    const eyeCenter = Offset(9, -5);
    canvas.drawCircle(eyeCenter, 7.5, Paint()..color = Colors.white);
    canvas.drawCircle(eyeCenter, 7.5, outlinePaint);
    canvas.drawCircle(
      const Offset(11.5, -5),
      2.8,
      Paint()..color = const Color(0xFF1F1F1F),
    );
    canvas.drawCircle(
      const Offset(12.3, -6.2),
      1.0,
      Paint()..color = Colors.white,
    );

    // Beak (upper & lower)
    final upperBeak = RRect.fromRectAndRadius(
      const Rect.fromLTWH(13, -1, 15, 7.5),
      const Radius.circular(3.5),
    );
    final lowerBeak = RRect.fromRectAndRadius(
      const Rect.fromLTWH(13, 5.5, 13, 6.0),
      const Radius.circular(3.0),
    );
    canvas.drawRRect(upperBeak, Paint()..color = const Color(0xFFF76E11));
    canvas.drawRRect(upperBeak, outlinePaint);
    canvas.drawRRect(lowerBeak, Paint()..color = const Color(0xFFE04810));
    canvas.drawRRect(lowerBeak, outlinePaint);

    // Animated Wing
    final flapOffset = controller.phase == GamePhase.dying ||
            controller.phase == GamePhase.gameOver
        ? 0.0
        : math.sin(controller.wingPhase) * 4.5;
    canvas.save();
    canvas.translate(-7, 2 + flapOffset);
    canvas.rotate(flapOffset * 0.06);
    const wingRect = Rect.fromLTWH(-11, -7, 21, 14);
    canvas.drawOval(wingRect, Paint()..color = const Color(0xFFFFF8DC));
    canvas.drawOval(wingRect, outlinePaint);
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant FlappyPainter oldDelegate) {
    return oldDelegate.controller != controller;
  }
}
