import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/character_state.dart';

class AnimatedCompanionCanvas extends StatefulWidget {
  final CharacterState state;
  final String speechText;
  final Offset pointingTarget;
  final double size;
  final VoidCallback? onTap;

  const AnimatedCompanionCanvas({
    super.key,
    required this.state,
    required this.speechText,
    this.pointingTarget = const Offset(0.5, 0.5),
    this.size = 180,
    this.onTap,
  });

  @override
  State<AnimatedCompanionCanvas> createState() => _AnimatedCompanionCanvasState();
}

class _AnimatedCompanionCanvasState extends State<AnimatedCompanionCanvas>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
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
          // Speech Bubble when character is talking, thinking, hinting, celebrating or encouraging
          if (widget.speechText.isNotEmpty)
            _buildSpeechBubble(context),

          const SizedBox(height: 8),

          // 2D Cartoon Character Canvas
          AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              return CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _CartoonCharacterPainter(
                  state: widget.state,
                  progress: _animController.value,
                  pointingTarget: widget.pointingTarget,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSpeechBubble(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: widget.state == CharacterState.celebrating
              ? Colors.amber
              : const Color(0xFF3F51B5).withOpacity(0.4),
          width: 2,
        ),
      ),
      child: Text(
        widget.speechText,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Color(0xFF1A237E),
          height: 1.4,
        ),
      ),
    );
  }
}

class _CartoonCharacterPainter extends CustomPainter {
  final CharacterState state;
  final double progress;
  final Offset pointingTarget;

  _CartoonCharacterPainter({
    required this.state,
    required this.progress,
    required this.pointingTarget,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.35;

    // Movement offsets based on state
    double offsetY = 0;
    double legOffset = 0;
    double armAngle = 0;

    switch (state) {
      case CharacterState.idle:
        offsetY = math.sin(progress * math.pi) * 4;
        break;
      case CharacterState.walking:
        offsetY = math.sin(progress * math.pi * 2) * 8;
        legOffset = math.cos(progress * math.pi * 2) * 14;
        break;
      case CharacterState.running:
        offsetY = math.sin(progress * math.pi * 4) * 14;
        legOffset = math.cos(progress * math.pi * 4) * 22;
        break;
      case CharacterState.pointing:
        armAngle = -math.pi / 4;
        offsetY = 0;
        break;
      case CharacterState.talking:
        offsetY = math.sin(progress * math.pi * 3) * 3;
        break;
      case CharacterState.thinking:
        offsetY = math.sin(progress * math.pi) * 2;
        break;
      case CharacterState.celebrating:
        offsetY = -math.sin(progress * math.pi) * 20;
        break;
      case CharacterState.encouraging:
        offsetY = math.sin(progress * math.pi) * 3;
        break;
      case CharacterState.hinting:
        offsetY = math.sin(progress * math.pi) * 4;
        break;
    }

    final bodyCenter = center + Offset(0, offsetY);

    // 1. Shadow underneath
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.15)
      ..style = PaintingStyle.fill;
    final shadowScale = 1.0 - (offsetY.abs() / 40);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, size.height * 0.92),
        width: radius * 1.6 * shadowScale,
        height: 14 * shadowScale,
      ),
      shadowPaint,
    );

    // 2. Legs / Feet
    final footPaint = Paint()..color = const Color(0xFFFF9800);
    // Left Foot
    canvas.drawCircle(
      Offset(bodyCenter.dx - radius * 0.45, bodyCenter.dy + radius * 0.9 + legOffset),
      radius * 0.22,
      footPaint,
    );
    // Right Foot
    canvas.drawCircle(
      Offset(bodyCenter.dx + radius * 0.45, bodyCenter.dy + radius * 0.9 - legOffset),
      radius * 0.22,
      footPaint,
    );

    // 3. Round Friendly Body (Golden Yellow / Warm Amber)
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE082),
          const Color(0xFFFFB300),
          const Color(0xFFFB8C00),
        ],
        center: const Alignment(-0.2, -0.3),
        radius: 0.9,
      ).createShader(Rect.fromCircle(center: bodyCenter, radius: radius));

    canvas.drawCircle(bodyCenter, radius, bodyPaint);

    // Body Outline
    final outlinePaint = Paint()
      ..color = const Color(0xFFE65100).withOpacity(0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    canvas.drawCircle(bodyCenter, radius, outlinePaint);

    // 4. Arms
    final armPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Left Arm
    if (state == CharacterState.pointing) {
      // Pointing Left Arm towards target
      canvas.drawLine(
        Offset(bodyCenter.dx - radius * 0.8, bodyCenter.dy + 5),
        Offset(bodyCenter.dx - radius * 1.5, bodyCenter.dy - 20),
        armPaint,
      );
      // Hand pointing finger
      canvas.drawCircle(
        Offset(bodyCenter.dx - radius * 1.55, bodyCenter.dy - 22),
        7,
        Paint()..color = const Color(0xFFFF9800),
      );
    } else if (state == CharacterState.celebrating) {
      // Both arms raised up high!
      canvas.drawLine(
        Offset(bodyCenter.dx - radius * 0.7, bodyCenter.dy),
        Offset(bodyCenter.dx - radius * 1.2, bodyCenter.dy - radius * 0.9),
        armPaint,
      );
      canvas.drawLine(
        Offset(bodyCenter.dx + radius * 0.7, bodyCenter.dy),
        Offset(bodyCenter.dx + radius * 1.2, bodyCenter.dy - radius * 0.9),
        armPaint,
      );
    } else if (state == CharacterState.hinting) {
      // Right arm holding glowing bulb
      canvas.drawLine(
        Offset(bodyCenter.dx + radius * 0.7, bodyCenter.dy),
        Offset(bodyCenter.dx + radius * 1.1, bodyCenter.dy - radius * 0.6),
        armPaint,
      );
      // Lightbulb
      final bulbCenter = Offset(bodyCenter.dx + radius * 1.2, bodyCenter.dy - radius * 0.8);
      canvas.drawCircle(
        bulbCenter,
        14,
        Paint()..color = Colors.amberAccent.withOpacity(0.8 + 0.2 * math.sin(progress * 10)),
      );
    } else {
      // Natural resting or waving arms
      canvas.drawLine(
        Offset(bodyCenter.dx - radius * 0.8, bodyCenter.dy + 8),
        Offset(bodyCenter.dx - radius * 1.1, bodyCenter.dy + 25),
        armPaint,
      );
      canvas.drawLine(
        Offset(bodyCenter.dx + radius * 0.8, bodyCenter.dy + 8),
        Offset(bodyCenter.dx + radius * 1.1, bodyCenter.dy + 25),
        armPaint,
      );
    }

    // 5. Friendly Cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFFF8A80).withOpacity(0.45)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(bodyCenter.dx - radius * 0.5, bodyCenter.dy + 12), radius * 0.16, cheekPaint);
    canvas.drawCircle(Offset(bodyCenter.dx + radius * 0.5, bodyCenter.dy + 12), radius * 0.16, cheekPaint);

    // 6. Expressive Big Eyes
    _drawEyes(canvas, bodyCenter, radius);

    // 7. Dynamic Mouth
    _drawMouth(canvas, bodyCenter, radius);

    // 8. Celebration Confetti / Thinking bubbles
    if (state == CharacterState.celebrating) {
      _drawCelebrationStars(canvas, bodyCenter, radius);
    } else if (state == CharacterState.thinking) {
      _drawThinkingBubbles(canvas, bodyCenter, radius);
    }
  }

  void _drawEyes(Canvas canvas, Offset center, double radius) {
    final eyeWhitePaint = Paint()..color = Colors.white;
    final pupilPaint = Paint()..color = const Color(0xFF1A237E);
    final highlightPaint = Paint()..color = Colors.white;

    final leftEyeCenter = Offset(center.dx - radius * 0.32, center.dy - radius * 0.15);
    final rightEyeCenter = Offset(center.dx + radius * 0.32, center.dy - radius * 0.15);
    final eyeRadius = radius * 0.24;

    // Blinking logic or squinting
    if (state == CharacterState.encouraging) {
      // Reassuring curved squint eyes ^ ^
      final squintPaint = Paint()
        ..color = const Color(0xFF1A237E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;

      final leftPath = Path()
        ..moveTo(leftEyeCenter.dx - 10, leftEyeCenter.dy + 2)
        ..quadraticBezierTo(leftEyeCenter.dx, leftEyeCenter.dy - 10, leftEyeCenter.dx + 10, leftEyeCenter.dy + 2);
      final rightPath = Path()
        ..moveTo(rightEyeCenter.dx - 10, rightEyeCenter.dy + 2)
        ..quadraticBezierTo(rightEyeCenter.dx, rightEyeCenter.dy - 10, rightEyeCenter.dx + 10, rightEyeCenter.dy + 2);

      canvas.drawPath(leftPath, squintPaint);
      canvas.drawPath(rightPath, squintPaint);
      return;
    }

    // Whites
    canvas.drawCircle(leftEyeCenter, eyeRadius, eyeWhitePaint);
    canvas.drawCircle(rightEyeCenter, eyeRadius, eyeWhitePaint);

    // Pupils looking at pointing target or straight
    double lookX = 0;
    double lookY = 0;
    if (state == CharacterState.pointing) {
      lookX = -4;
    } else if (state == CharacterState.thinking) {
      lookX = 3;
      lookY = -4; // Looking up in thought
    }

    final leftPupil = leftEyeCenter + Offset(lookX, lookY);
    final rightPupil = rightEyeCenter + Offset(lookX, lookY);

    canvas.drawCircle(leftPupil, eyeRadius * 0.62, pupilPaint);
    canvas.drawCircle(rightPupil, eyeRadius * 0.62, pupilPaint);

    // Sparkling Highlights
    canvas.drawCircle(leftPupil - const Offset(3, 3), 4, highlightPaint);
    canvas.drawCircle(rightPupil - const Offset(3, 3), 4, highlightPaint);
  }

  void _drawMouth(Canvas canvas, Offset center, double radius) {
    final mouthPaint = Paint()
      ..color = const Color(0xFF880E4F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final mouthCenter = Offset(center.dx, center.dy + radius * 0.32);

    if (state == CharacterState.talking) {
      // Moving open mouth
      final mouthHeight = 6.0 + 8.0 * (math.sin(progress * math.pi * 4).abs());
      final openMouthPaint = Paint()
        ..color = const Color(0xFFC2185B)
        ..style = PaintingStyle.fill;
      canvas.drawOval(
        Rect.fromCenter(center: mouthCenter, width: 22, height: mouthHeight),
        openMouthPaint,
      );
    } else if (state == CharacterState.celebrating) {
      // Big open happy smile
      final happyPath = Path()
        ..moveTo(mouthCenter.dx - 16, mouthCenter.dy - 2)
        ..quadraticBezierTo(mouthCenter.dx, mouthCenter.dy + 18, mouthCenter.dx + 16, mouthCenter.dy - 2);
      final fillHappy = Paint()
        ..color = const Color(0xFFD81B60)
        ..style = PaintingStyle.fill;
      canvas.drawPath(happyPath, fillHappy);
      canvas.drawPath(happyPath, mouthPaint);
    } else if (state == CharacterState.thinking) {
      // Small cute 'o' mouth
      canvas.drawCircle(mouthCenter, 5, mouthPaint);
    } else {
      // Warm gentle smile
      final smilePath = Path()
        ..moveTo(mouthCenter.dx - 12, mouthCenter.dy)
        ..quadraticBezierTo(mouthCenter.dx, mouthCenter.dy + 10, mouthCenter.dx + 12, mouthCenter.dy);
      canvas.drawPath(smilePath, mouthPaint);
    }
  }

  void _drawCelebrationStars(Canvas canvas, Offset center, double radius) {
    final starPaint = Paint()..color = Colors.amber;
    final starOffsets = [
      Offset(center.dx - radius * 1.3, center.dy - radius * 0.8),
      Offset(center.dx + radius * 1.3, center.dy - radius * 0.7),
      Offset(center.dx, center.dy - radius * 1.4),
    ];
    for (final pt in starOffsets) {
      canvas.drawCircle(pt, 5 + 3 * math.sin(progress * 8), starPaint);
    }
  }

  void _drawThinkingBubbles(Canvas canvas, Offset center, double radius) {
    final bubblePaint = Paint()..color = const Color(0xFF3F51B5).withOpacity(0.4);
    canvas.drawCircle(Offset(center.dx + radius * 0.9, center.dy - radius * 0.9), 6, bubblePaint);
    canvas.drawCircle(Offset(center.dx + radius * 1.2, center.dy - radius * 1.2), 10, bubblePaint);
  }

  @override
  bool shouldRepaint(covariant _CartoonCharacterPainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.progress != progress ||
        oldDelegate.pointingTarget != pointingTarget;
  }
}
