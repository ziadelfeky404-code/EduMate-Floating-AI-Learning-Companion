import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../character/controllers/character_controller.dart';
import '../../character/widgets/lottie_mascot.dart';

class FloatingCompanionOverlay extends StatefulWidget {
  final MascotAnimationController controller;
  final String mascotName;
  final Color mascotColor;
  final String characterId;
  final bool isArabic;
  final bool captionsEnabled;
  final bool animate;
  final double opacity;
  final VoidCallback onQuickHelp;

  const FloatingCompanionOverlay({
    super.key,
    required this.controller,
    required this.mascotName,
    required this.mascotColor,
    this.characterId = 'adventurer',
    required this.isArabic,
    required this.captionsEnabled,
    required this.animate,
    this.opacity = 0.88,
    required this.onQuickHelp,
  });

  @override
  State<FloatingCompanionOverlay> createState() =>
      _FloatingCompanionOverlayState();
}

class _FloatingCompanionOverlayState extends State<FloatingCompanionOverlay> {
  Offset? _position;
  bool _expanded = false;
  bool _dragging = false;
  Timer? _wanderTimer;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _syncRoaming();
    _scheduleWander();
  }

  @override
  void didUpdateWidget(covariant FloatingCompanionOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      _syncRoaming();
      _scheduleWander();
    }
  }

  void _syncRoaming() {
    // Drive controller roaming so the character walks/runs with proper states.
    if (widget.animate) {
      widget.controller.setRoamingEnabled(true);
    } else {
      widget.controller.setRoamingEnabled(false);
    }
  }

  void _scheduleWander() {
    _wanderTimer?.cancel();
    _wanderTimer = null;
    if (!mounted || !widget.animate || _expanded || _dragging) return;
    final delay = Duration(milliseconds: 2200 + _random.nextInt(2600));
    _wanderTimer = Timer(delay, _wanderStep);
  }

  void _wanderStep() {
    if (!mounted || !widget.animate || _expanded || _dragging) {
      _scheduleWander();
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) {
      _scheduleWander();
      return;
    }
    final constraints = box.constraints;
    final width = _expanded ? 210.0 : 92.0;
    final height = _expanded ? 205.0 : 102.0;
    final maxX = (constraints.maxWidth - width - 8).clamp(8.0, 10000.0);
    final maxY = (constraints.maxHeight - height - 8).clamp(8.0, 10000.0);
    final current = _position ?? Offset(maxX, maxY);
    // Pick a playful nearby target so movement feels like roaming, not teleporting.
    final dx = (_random.nextDouble() * maxX).clamp(8.0, maxX);
    final dy = (_random.nextDouble() * maxY).clamp(8.0, maxY);
    Offset target = Offset(dx.toDouble(), dy.toDouble());
    // Limit jump distance for nicer character-like wandering.
    final delta = target - current;
    final dist = delta.distance;
    const maxStep = 220.0;
    if (dist > maxStep && dist > 0) {
      target = current + delta / dist * maxStep;
      target = Offset(
        target.dx.clamp(8.0, maxX).toDouble(),
        target.dy.clamp(8.0, maxY).toDouble(),
      );
    }
    setState(() => _position = target);
    _scheduleWander();
  }

  @override
  void dispose() {
    _wanderTimer?.cancel();
    _wanderTimer = null;
    // Do not force-disable controller roaming here; other surfaces may use it.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = _expanded ? 210.0 : 92.0;
        final height = _expanded ? 205.0 : 102.0;
        final maxX =
            (constraints.maxWidth - width - 8).clamp(8.0, double.infinity);
        final maxY =
            (constraints.maxHeight - height - 8).clamp(8.0, double.infinity);
        final position = _position ??
            Offset(
              maxX.toDouble(),
              maxY.toDouble(),
            );
        final safePosition = Offset(
          position.dx.clamp(8.0, maxX).toDouble(),
          position.dy.clamp(8.0, maxY).toDouble(),
        );

        return AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) => Stack(
            children: [
              AnimatedPositioned(
                duration: _dragging
                    ? Duration.zero
                    : const Duration(milliseconds: 1800),
                curve: Curves.easeInOutCubic,
                left: safePosition.dx,
                top: safePosition.dy,
                child: GestureDetector(
                  onPanStart: (_) {
                    _dragging = true;
                    _wanderTimer?.cancel();
                  },
                  onPanUpdate: (details) {
                    setState(() {
                      _position = Offset(
                        (safePosition.dx + details.delta.dx)
                            .clamp(8.0, maxX)
                            .toDouble(),
                        (safePosition.dy + details.delta.dy)
                            .clamp(8.0, maxY)
                            .toDouble(),
                      );
                    });
                  },
                  onPanEnd: (_) {
                    _dragging = false;
                    _scheduleWander();
                  },
                  onPanCancel: () {
                    _dragging = false;
                    _scheduleWander();
                  },
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: _expanded ? _buildExpanded() : _buildCollapsed(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCollapsed() {
    final opacity = widget.animate ? widget.opacity : 1.0;
    return Opacity(
      opacity: opacity.clamp(0.35, 1.0),
      child: Tooltip(
        message: widget.isArabic
            ? 'افتح ${widget.mascotName}'
            : 'Open ${widget.mascotName}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              setState(() => _expanded = true);
              _wanderTimer?.cancel();
            },
            child: Container(
              width: 84,
              height: 92,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.94),
                shape: BoxShape.circle,
                border: Border.all(color: widget.mascotColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: widget.mascotColor.withValues(alpha: 0.2),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: LottieMascot(
                state: widget.controller.currentState,
                size: 72,
                animate: widget.animate,
                bodyColor: widget.mascotColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpanded() {
    final opacity =
        widget.animate ? ((widget.opacity + 0.08).clamp(0.45, 1.0)) : 1.0;
    return Opacity(
      opacity: opacity,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 202,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.98),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: widget.mascotColor.withValues(alpha: 0.7),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.mascotName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    tooltip: widget.isArabic ? 'تصغير' : 'Minimize',
                    visualDensity: VisualDensity.compact,
                    constraints:
                        const BoxConstraints(minWidth: 40, minHeight: 40),
                    onPressed: () {
                      setState(() => _expanded = false);
                      _scheduleWander();
                    },
                    icon: const Icon(Icons.remove_rounded),
                  ),
                ],
              ),
              if (widget.captionsEnabled)
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.paleBlue,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    widget.controller.currentSpeech,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ),
              LottieMascot(
                state: widget.controller.currentState,
                size: 84,
                animate: widget.animate,
                bodyColor: widget.mascotColor,
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: widget.onQuickHelp,
                  icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                  label: Text(widget.isArabic ? 'ساعدني' : 'Help me'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    backgroundColor: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
