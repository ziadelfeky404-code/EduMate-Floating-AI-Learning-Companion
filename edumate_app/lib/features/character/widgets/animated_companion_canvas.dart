import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/character_state.dart';
import '../models/mascot_character.dart';
import 'rive_mascot_view.dart';

class AnimatedCompanionCanvas extends StatefulWidget {
  final CharacterState state;
  final String speechText;
  final Offset pointingTarget;
  final Offset position;
  final bool facingLeft;
  final double size;
  final VoidCallback? onTap;
  final Color mascotColor;
  final String characterId;
  final bool showCaption;
  final bool animate;
  final String? riveAssetPath;

  const AnimatedCompanionCanvas({
    super.key,
    required this.state,
    required this.speechText,
    this.pointingTarget = const Offset(0.5, 0.5),
    this.position = const Offset(0.5, 0.5),
    this.facingLeft = false,
    this.size = 180,
    this.onTap,
    this.mascotColor = const Color(0xFF42A5F5),
    this.characterId = 'adventurer',
    this.showCaption = true,
    this.animate = true,
    this.riveAssetPath = MascotRiveAssets.defaultAssetPath,
  });

  @override
  State<AnimatedCompanionCanvas> createState() =>
      _AnimatedCompanionCanvasState();
}

class _AnimatedCompanionCanvasState extends State<AnimatedCompanionCanvas>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: _durationForState(widget.state),
    );
    if (_shouldAnimate) {
      _animController.repeat();
    } else {
      _animController.value = 0;
    }
  }

  bool get _shouldAnimate =>
      widget.animate && widget.riveAssetPath == null;

  Duration _durationForState(CharacterState state) {
    switch (state) {
      case CharacterState.walking:
        return const Duration(milliseconds: 420);
      case CharacterState.running:
        return const Duration(milliseconds: 220);
      case CharacterState.talking:
        return const Duration(milliseconds: 360);
      case CharacterState.celebrating:
        return const Duration(milliseconds: 620);
      case CharacterState.encouraging:
        return const Duration(milliseconds: 760);
      case CharacterState.thinking:
      case CharacterState.pointingLeft:
      case CharacterState.pointingRight:
        return const Duration(milliseconds: 1200);
      case CharacterState.idle:
      case CharacterState.sleeping:
        return const Duration(milliseconds: 1600);
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedCompanionCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_shouldAnimate) {
      _animController.stop();
      _animController.value = 0;
      return;
    }
    if (oldWidget.state != widget.state || !oldWidget.animate || oldWidget.riveAssetPath != null) {
      _animController.duration = _durationForState(widget.state);
      _animController.repeat();
    } else if (!_animController.isAnimating) {
      _animController.repeat();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showCaption && widget.speechText.isNotEmpty)
            _buildSpeechBubble(context),
          if (widget.showCaption && widget.speechText.isNotEmpty)
            const SizedBox(height: 8),
          _buildCharacter(),
        ],
      ),
    );
  }

  Widget _buildCharacter() {
    final riveAssetPath = widget.riveAssetPath;
    if (riveAssetPath != null) {
      return RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: RiveMascotView(
            assetPath: riveAssetPath,
            state: widget.state,
            position: widget.position,
            facingLeft: widget.facingLeft,
            animate: widget.animate,
          ),
        ),
      );
    }

    final character = MascotCharacter.fromId(widget.characterId);
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, _) => RepaintBoundary(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: character.isSprite
              ? _SpriteCharacter(
                  character: character,
                  state: widget.state,
                  t: widget.animate ? _animController.value : 0.0,
                  facingLeft: widget.facingLeft,
                  size: widget.size,
                  accent: widget.mascotColor,
                )
              : _FallbackCharacter(
                  state: widget.state,
                  t: widget.animate ? _animController.value : 0.0,
                  facingLeft: widget.facingLeft,
                  size: widget.size,
                  color: widget.mascotColor,
                ),
        ),
      ),
    );
  }

  Widget _buildSpeechBubble(BuildContext context) {
    final highContrast = Theme.of(context).brightness == Brightness.dark;
    final foreground = highContrast ? Colors.white : const Color(0xFF1A237E);
    final borderColor = widget.state == CharacterState.celebrating
        ? Colors.amber
        : (highContrast
            ? const Color(0xFF00E5FF)
            : const Color(0xFF3F51B5).withOpacity(0.4));
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 200, maxWidth: 420),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: highContrast ? const Color(0xFF122235) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(highContrast ? 0.3 : 0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Text(
          widget.speechText,
          textAlign: TextAlign.center,
          softWrap: true,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: foreground,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

class _SpriteCharacter extends StatelessWidget {
  final MascotCharacter character;
  final CharacterState state;
  final double t; // 0..1 animation progress
  final bool facingLeft;
  final double size;
  final Color accent;

  const _SpriteCharacter({
    required this.character,
    required this.state,
    required this.t,
    required this.facingLeft,
    required this.size,
    required this.accent,
  });

  String _pose() {
    final phase = t; // 0..1
    switch (state) {
      case CharacterState.idle:
        return phase < 0.55 ? 'idle' : 'stand';
      case CharacterState.sleeping:
        return phase < 0.5 ? 'duck' : 'idle';
      case CharacterState.walking:
        return phase < 0.5 ? 'walk1' : 'walk2';
      case CharacterState.running:
        return phase < 0.5 ? 'walk1' : 'walk2';
      case CharacterState.talking:
        return phase < 0.45 ? 'talk' : 'idle';
      case CharacterState.celebrating:
        if (phase < 0.28) return 'jump';
        if (phase < 0.52) return 'cheer1';
        if (phase < 0.76) return 'cheer2';
        return 'jump';
      case CharacterState.encouraging:
        return phase < 0.5 ? 'talk' : 'cheer1';
      case CharacterState.thinking:
        return phase < 0.5 ? 'stand' : 'idle';
      case CharacterState.pointingLeft:
      case CharacterState.pointingRight:
        return phase < 0.5 ? 'stand' : 'talk';
    }
  }

  @override
  Widget build(BuildContext context) {
    final pose = _pose();
    final asset = character.poseAsset(pose);

    // Motion feel: bob, hop, squash-stretch to make sprites lively/game-like.
    double dy = 0;
    double dx = 0;
    double scaleX = 1;
    double scaleY = 1;
    final p = t * math.pi * 2;
    switch (state) {
      case CharacterState.idle:
        dy = math.sin(t * math.pi * 2) * 2.5;
        scaleY = 1.0 + math.sin(t * math.pi * 2) * 0.012;
        scaleX = 1.0 - math.sin(t * math.pi * 2) * 0.008;
        break;
      case CharacterState.sleeping:
        dy = math.sin(t * math.pi) * 1.2;
        scaleY = 0.985 + math.sin(t * math.pi) * 0.012;
        break;
      case CharacterState.walking:
        dy = -math.sin(t * math.pi * 2).abs() * 7.5;
        dx = math.sin(t * math.pi * 2) * 0.8;
        scaleY = 1.0 - math.sin(t * math.pi * 2).abs() * 0.035;
        scaleX = 1.0 + math.sin(t * math.pi * 2).abs() * 0.025;
        break;
      case CharacterState.running:
        dy = -math.sin(t * math.pi * 2).abs() * 13.0;
        dx = math.sin(t * math.pi * 2) * 2.0;
        scaleY = 1.0 - math.sin(t * math.pi * 2).abs() * 0.05;
        scaleX = 1.0 + math.sin(t * math.pi * 2).abs() * 0.035;
        break;
      case CharacterState.talking:
        dy = math.sin(p) * 2.2;
        scaleY = 1.0 + math.sin(p) * 0.02;
        scaleX = 1.0 - math.sin(p) * 0.01;
        break;
      case CharacterState.celebrating:
        dy = -math.sin(t * math.pi).abs() * size * 0.16;
        scaleY = 1.0 + (0.5 - (t - 0.5).abs()) * 0.1;
        scaleX = 1.0 - (0.5 - (t - 0.5).abs()) * 0.05;
        break;
      case CharacterState.encouraging:
        dy = -math.sin(t * math.pi).abs() * 6.0;
        scaleY = 1.0 + math.sin(t * math.pi).abs() * 0.035;
        break;
      case CharacterState.thinking:
        dy = math.sin(t * math.pi * 2) * 1.8;
        dx = math.sin(t * math.pi) * 1.2;
        break;
      case CharacterState.pointingLeft:
        dx = -3.0 + math.sin(t * math.pi) * 0.5;
        dy = math.sin(t * math.pi) * 1.5;
        break;
      case CharacterState.pointingRight:
        dx = 3.0 - math.sin(t * math.pi) * 0.5;
        dy = math.sin(t * math.pi) * 1.5;
        break;
    }

    final shadowScale = (1.0 - (dy.abs() / (size * 0.7))).clamp(0.6, 1.0);
    final shadowOpacity = (0.22 - dy.abs() / (size * 3)).clamp(0.08, 0.22);

    Widget image = Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none, // crisp platformer look
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => _FallbackCharacter(
        state: state,
        t: t,
        facingLeft: false,
        size: size,
        color: accent,
      ),
    );

    // Sprites face right by default in this set; mirror when facing left.
    if (facingLeft) {
      image = Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
        child: image,
      );
    }

    // Celebration sparkles (simple, drawn above sprite)
    final showSparkles = state == CharacterState.celebrating;

    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          bottom: size * 0.02,
          child: Transform.scale(
            scaleX: shadowScale,
            child: Container(
              width: size * 0.42,
              height: size * 0.06,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(shadowOpacity),
                borderRadius: BorderRadius.circular(size),
              ),
            ),
          ),
        ),
        if (showSparkles)
          Positioned(
            top: 0,
            child: SizedBox(
              width: size,
              height: size * 0.5,
              child: CustomPaint(
                painter: _SparklePainter(progress: t, color: accent),
              ),
            ),
          ),
        Transform.translate(
          offset: Offset(dx, dy),
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.diagonal3Values(scaleX, scaleY, 1.0),
            child: image,
          ),
        ),
      ],
    );
  }
}

class _SparklePainter extends CustomPainter {
  final double progress;
  final Color color;
  _SparklePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final points = const [
      Offset(0.15, 0.7),
      Offset(0.85, 0.6),
      Offset(0.5, 0.2),
      Offset(0.25, 0.3),
      Offset(0.75, 0.25),
    ];
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final phase = (progress + i * 0.17) % 1.0;
      final r = (2.0 + 3.0 * math.sin(phase * math.pi)) * (size.width / 80);
      paint.color = (i.isEven ? Colors.amber : color).withOpacity(
        0.35 + 0.5 * math.sin(phase * math.pi),
      );
      _drawStar(canvas, Offset(p.dx * size.width, p.dy * size.height), r, paint);
    }
  }

  void _drawStar(Canvas canvas, Offset c, double r, Paint paint) {
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final a = (i * math.pi / 4) - math.pi / 2;
      final rr = i.isEven ? r : r * 0.45;
      final x = c.dx + math.cos(a) * rr;
      final y = c.dy + math.sin(a) * rr;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _FallbackCharacter extends StatelessWidget {
  final CharacterState state;
  final double t;
  final bool facingLeft;
  final double size;
  final Color color;

  const _FallbackCharacter({
    required this.state,
    required this.t,
    required this.facingLeft,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final bob = math.sin(t * math.pi) * 3;
    final emoji = switch (state) {
      CharacterState.celebrating => '🎉',
      CharacterState.talking => '💬',
      CharacterState.thinking => '🤔',
      CharacterState.sleeping => '😴',
      CharacterState.running => '🏃',
      CharacterState.walking => '🚶',
      _ => '😊',
    };
    return Transform.translate(
      offset: Offset(0, bob),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(facingLeft ? -1.0 : 1.0, 1.0, 1.0),
        child: Container(
          width: size * 0.78,
          height: size * 0.78,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [Color.lerp(color, Colors.white, 0.55)!, color],
              center: const Alignment(-0.2, -0.3),
            ),
            border: Border.all(
              color: Color.lerp(color, Colors.black, 0.25)!,
              width: 3,
            ),
          ),
          child: Center(
            child: Text(emoji, style: TextStyle(fontSize: size * 0.28)),
          ),
        ),
      ),
    );
  }
}
