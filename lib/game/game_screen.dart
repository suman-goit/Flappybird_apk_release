import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'flappy_game_controller.dart';
import 'flappy_painter.dart';
import 'game_models.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.controller});

  final FlappyGameController? controller;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final FlappyGameController _controller;
  late final bool _ownsController;
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode();

  Duration? _lastTickTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        FlappyGameController(
          onFlap: _handleFlapFeedback,
          onScore: _handleScoreFeedback,
          onCrash: _handleCrashFeedback,
        );

    _ticker = createTicker(_onTick)..start();
  }

  void _handleFlapFeedback() {
    if (_controller.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  void _handleScoreFeedback() {
    if (_controller.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void _handleCrashFeedback() {
    if (_controller.hapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
  }

  void _onTick(Duration elapsed) {
    final previous = _lastTickTime;
    _lastTickTime = elapsed;
    if (previous == null) return;

    final dt = (elapsed - previous).inMicroseconds / 1000000.0;
    _controller.update(dt);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _controller.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _focusNode.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.space ||
            event.logicalKey == LogicalKeyboardKey.arrowUp)) {
      _controller.flap();
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _controller.togglePause();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: LayoutBuilder(
          builder: (context, constraints) {
            _controller.setViewportSize(
              Size(constraints.maxWidth, constraints.maxHeight),
            );

            return Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => _controller.flap(),
                  child: CustomPaint(
                    painter: FlappyPainter(controller: _controller),
                    size: Size.infinite,
                  ),
                ),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return SafeArea(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildTopControls(),
                          if (_controller.phase == GamePhase.playing ||
                              _controller.phase == GamePhase.dying)
                            _buildLiveScore(),
                          if (_controller.phase == GamePhase.ready)
                            _buildReadyOverlay(),
                          if (_controller.phase == GamePhase.paused)
                            _buildPausedOverlay(),
                          if (_controller.phase == GamePhase.gameOver)
                            _buildGameOverOverlay(),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopControls() {
    final showPause = _controller.phase == GamePhase.playing ||
        _controller.phase == GamePhase.paused;

    return Positioned(
      top: 12,
      right: 16,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _HudIconButton(
            icon: _controller.hapticsEnabled
                ? Icons.vibration_rounded
                : Icons.smartphone_rounded,
            tooltip: _controller.hapticsEnabled
                ? 'Disable haptics'
                : 'Enable haptics',
            onPressed: _controller.toggleHaptics,
          ),
          if (showPause) ...[
            const SizedBox(width: 8),
            _HudIconButton(
              icon: _controller.phase == GamePhase.paused
                  ? Icons.play_arrow_rounded
                  : Icons.pause_rounded,
              tooltip: _controller.phase == GamePhase.paused
                  ? 'Resume game'
                  : 'Pause game',
              onPressed: _controller.togglePause,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLiveScore() {
    return Positioned(
      top: 28,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: _OutlinedText(
            '${_controller.score}',
            fontSize: 54,
            fillColor: Colors.white,
            strokeColor: const Color(0xFF2B2B2B),
            strokeWidth: 6,
          ),
        ),
      ),
    );
  }

  Widget _buildReadyOverlay() {
    return IgnorePointer(
      child: Column(
        children: [
          const SizedBox(height: 52),
          const _OutlinedText(
            'FLAPPY BIRD',
            fontSize: 40,
            fillColor: Color(0xFFFFE14D),
            strokeColor: Color(0xFF3E2723),
            strokeWidth: 6,
          ),
          const SizedBox(height: 12),
          if (_controller.bestScore > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF543847).withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white70, width: 1.5),
              ),
              child: Text(
                'BEST: ${_controller.bestScore}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  fontSize: 14,
                ),
              ),
            ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white54, width: 1.5),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.touch_app_rounded, color: Colors.white, size: 24),
                SizedBox(width: 8),
                Text(
                  'TAP TO FLAP',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 150),
        ],
      ),
    );
  }

  Widget _buildPausedOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.45),
      child: Center(
        child: Container(
          width: 280,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFFDED895),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF543847), width: 4),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                blurRadius: 16,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _OutlinedText(
                'PAUSED',
                fontSize: 32,
                fillColor: Colors.white,
                strokeColor: Color(0xFF543847),
                strokeWidth: 5,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: _GameActionButton(
                  label: 'RESUME',
                  icon: Icons.play_arrow_rounded,
                  color: const Color(0xFF73BF2E),
                  onPressed: _controller.resume,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: _GameActionButton(
                  label: 'RESTART',
                  icon: Icons.refresh_rounded,
                  color: const Color(0xFFF7941D),
                  onPressed: _controller.restart,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    final medal = Medal.fromScore(_controller.score);

    return Container(
      color: Colors.black.withValues(alpha: 0.28),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _OutlinedText(
                'GAME OVER',
                fontSize: 42,
                fillColor: Color(0xFFF77F00),
                strokeColor: Color(0xFF3E2723),
                strokeWidth: 6,
              ),
              const SizedBox(height: 18),
              Container(
                constraints: const BoxConstraints(maxWidth: 320),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFDED895),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF543847), width: 4),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 18,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          const Text(
                            'MEDAL',
                            style: TextStyle(
                              color: Color(0xFFAA6C39),
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _MedalBadge(medal: medal),
                          const SizedBox(height: 6),
                          Text(
                            medal == Medal.none ? 'TRY FOR 10' : medal.label,
                            style: const TextStyle(
                              color: Color(0xFF543847),
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'SCORE',
                            style: TextStyle(
                              color: Color(0xFFAA6C39),
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 1.2,
                            ),
                          ),
                          Text(
                            '${_controller.score}',
                            style: const TextStyle(
                              color: Color(0xFF2B2B2B),
                              fontWeight: FontWeight.w900,
                              fontSize: 32,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_controller.isNewBest)
                                Container(
                                  margin: const EdgeInsets.only(right: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE53935),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'NEW',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              const Text(
                                'BEST',
                                style: TextStyle(
                                  color: Color(0xFFAA6C39),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${_controller.bestScore}',
                            style: const TextStyle(
                              color: Color(0xFF2B2B2B),
                              fontWeight: FontWeight.w900,
                              fontSize: 32,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _GameActionButton(
                label: 'PLAY AGAIN',
                icon: Icons.play_arrow_rounded,
                color: const Color(0xFF73BF2E),
                onPressed: _controller.restart,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HudIconButton extends StatelessWidget {
  const _HudIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.28),
      shape: const CircleBorder(
        side: BorderSide(color: Colors.white60, width: 1.5),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        tooltip: tooltip,
        onPressed: onPressed,
      ),
    );
  }
}

class _GameActionButton extends StatelessWidget {
  const _GameActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 26),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF2B3A18), width: 2.5),
        ),
        elevation: 6,
      ),
    );
  }
}

class _MedalBadge extends StatelessWidget {
  const _MedalBadge({required this.medal});

  final Medal medal;

  @override
  Widget build(BuildContext context) {
    final (bgColor, rimColor, iconColor) = switch (medal) {
      Medal.none => (
          const Color(0xFFC8BE78),
          const Color(0xFFAFA45E),
          const Color(0xFF9C9250),
        ),
      Medal.bronze => (
          const Color(0xFFCD7F32),
          const Color(0xFF8C4E12),
          const Color(0xFFFFE0B2),
        ),
      Medal.silver => (
          const Color(0xFFD8DEE9),
          const Color(0xFF7B8898),
          Colors.white,
        ),
      Medal.gold => (
          const Color(0xFFFFD54F),
          const Color(0xFFC68400),
          Colors.white,
        ),
      Medal.platinum => (
          const Color(0xFF80DEEA),
          const Color(0xFF00838F),
          Colors.white,
        ),
    };

    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: rimColor, width: 4),
        boxShadow: medal == Medal.none
            ? null
            : const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
      ),
      child: Icon(
        medal == Medal.none ? Icons.emoji_events_outlined : Icons.star_rounded,
        color: iconColor,
        size: 32,
      ),
    );
  }
}

class _OutlinedText extends StatelessWidget {
  const _OutlinedText(
    this.text, {
    required this.fontSize,
    required this.fillColor,
    required this.strokeColor,
    required this.strokeWidth,
  });

  final String text;
  final double fontSize;
  final Color fillColor;
  final Color strokeColor;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ExcludeSemantics(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = strokeWidth
                ..strokeJoin = StrokeJoin.round
                ..color = strokeColor,
            ),
          ),
        ),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: fillColor,
            shadows: const [
              Shadow(
                color: Colors.black38,
                offset: Offset(0, 3),
                blurRadius: 4,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
