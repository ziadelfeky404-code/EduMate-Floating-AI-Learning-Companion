import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/accessible_theme.dart';
import '../controllers/character_controller.dart';
import 'animated_companion_canvas.dart';

/// Renders the mascot at its animated position and enables tap-to-move.
/// When [animate] is true, also enables idle roaming (game-like wandering).
class MascotMotionStage extends StatefulWidget {
  final MascotAnimationController controller;
  final double width;
  final double height;
  final double mascotSize;
  final Color mascotColor;
  final String characterId;
  final bool showCaption;
  final bool animate;

  const MascotMotionStage({
    super.key,
    required this.controller,
    required this.width,
    required this.height,
    required this.mascotSize,
    required this.mascotColor,
    this.characterId = 'adventurer',
    required this.showCaption,
    required this.animate,
  });

  @override
  State<MascotMotionStage> createState() => _MascotMotionStageState();
}

class _MascotMotionStageState extends State<MascotMotionStage> {
  @override
  void initState() {
    super.initState();
    _syncRoaming();
  }

  @override
  void didUpdateWidget(covariant MascotMotionStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate ||
        oldWidget.controller != widget.controller) {
      if (oldWidget.controller != widget.controller) {
        oldWidget.controller.setRoamingEnabled(false);
      }
      _syncRoaming();
    }
  }

  @override
  void dispose() {
    widget.controller.setRoamingEnabled(false);
    super.dispose();
  }

  void _syncRoaming() {
    widget.controller.setRoamingEnabled(widget.animate);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              final hasCaption = widget.showCaption &&
                  controller.currentSpeech.trim().isNotEmpty;
              final captionHeight = hasCaption ? 132.0 : 0.0;
              final maxLeft = (constraints.maxWidth - widget.mascotSize)
                  .clamp(0.0, double.infinity)
                  .toDouble();
              final maxTop =
                  (constraints.maxHeight - widget.mascotSize - captionHeight)
                      .clamp(0.0, double.infinity)
                      .toDouble();

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  final left =
                      (details.localPosition.dx - widget.mascotSize / 2)
                          .clamp(0.0, maxLeft)
                          .toDouble();
                  final top = (details.localPosition.dy -
                          captionHeight -
                          widget.mascotSize / 2)
                      .clamp(0.0, maxTop)
                      .toDouble();
                  unawaited(
                    controller.moveTo(
                      Offset(
                        maxLeft == 0 ? controller.position.dx : left / maxLeft,
                        maxTop == 0 ? controller.position.dy : top / maxTop,
                      ),
                    ),
                  );
                },
                child: ValueListenableBuilder<Offset>(
                  valueListenable: controller.positionListenable,
                  builder: (context, position, _) => Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (hasCaption)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height: captionHeight,
                          child: _StageCaption(text: controller.currentSpeech),
                        ),
                      AnimatedPositioned(
                        duration: const Duration(milliseconds: 33),
                        curve: Curves.linear,
                        left: position.dx * maxLeft,
                        top: captionHeight + position.dy * maxTop,
                        width: widget.mascotSize,
                        child: AnimatedCompanionCanvas(
                          state: controller.currentState,
                          speechText: controller.currentSpeech,
                          pointingTarget: controller.pointingTarget,
                          position: position,
                          facingLeft: controller.facingLeft,
                          size: widget.mascotSize,
                          mascotColor: widget.mascotColor,
                          characterId: widget.characterId,
                          showCaption: false,
                          animate: widget.animate,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _StageCaption extends StatelessWidget {
  final String text;

  const _StageCaption({required this.text});

  @override
  Widget build(BuildContext context) {
    final highContrast = AccessibleTheme.isHighContrast(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: highContrast
                ? AppColors.highContrastSurface
                : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: highContrast
                  ? AppColors.highContrastAccent
                  : const Color(0xFFB3D9F5),
              width: highContrast ? 2 : 1.5,
            ),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: highContrast
                  ? AppColors.highContrastText
                  : const Color(0xFF1A237E),
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}
