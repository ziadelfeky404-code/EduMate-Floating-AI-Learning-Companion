import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/character_state.dart';

class MascotAnimationController extends ChangeNotifier {
  static const Duration _movementFrame = Duration(milliseconds: 33);
  static const Offset _center = Offset(0.5, 0.5);

  CharacterState _currentState = CharacterState.idle;
  String _currentSpeech = 'أهلاً يا بطل! أنا معاك، يلا نتعلّم سوا 🌟';
  int _consecutiveMistakes = 0;
  Offset _pointingTarget = _center;
  final ValueNotifier<Offset> _position = ValueNotifier(_center);
  bool _facingLeft = false;

  Timer? _movementTimer;
  Completer<void>? _movementCompleter;
  Offset _movementStart = _center;
  Offset _movementDestination = _center;
  Duration _movementDuration = Duration.zero;
  Duration _movementElapsed = Duration.zero;

  // Idle roaming: makes the mascot wander around the stage like a game character.
  Timer? _roamTimer;
  bool _roamingEnabled = false;
  final math.Random _random = math.Random();

  CharacterState get currentState => _currentState;
  String get currentSpeech => _currentSpeech;
  int get consecutiveMistakes => _consecutiveMistakes;
  Offset get pointingTarget => _pointingTarget;
  Offset get position => _position.value;
  ValueListenable<Offset> get positionListenable => _position;
  bool get facingLeft => _facingLeft;
  bool get roamingEnabled => _roamingEnabled;

  void setState(
    CharacterState newState, {
    String? speechMessage,
    Offset? target,
  }) {
    _cancelMovement();
    _currentState = newState;
    if (speechMessage != null) {
      _currentSpeech = speechMessage;
    }
    if (target != null) {
      _pointingTarget = _normalize(target);
    }
    if (newState == CharacterState.pointingLeft) {
      _facingLeft = true;
    } else if (newState == CharacterState.pointingRight) {
      _facingLeft = false;
    }
    notifyListeners();
    _scheduleRoam();
  }

  /// Enable/disable automatic idle roaming on the motion stage.
  void setRoamingEnabled(bool enabled) {
    if (_roamingEnabled == enabled) return;
    _roamingEnabled = enabled;
    if (!enabled) {
      _roamTimer?.cancel();
      _roamTimer = null;
    } else {
      _scheduleRoam();
    }
  }

  void _scheduleRoam() {
    _roamTimer?.cancel();
    _roamTimer = null;
    if (!_roamingEnabled) return;
    // Only roam when idling (not while talking, celebrating, pointing, etc.).
    if (_currentState != CharacterState.idle) return;
    final delayMs = 1800 + _random.nextInt(2600);
    _roamTimer = Timer(Duration(milliseconds: delayMs), _performRoamStep);
  }

  Future<void> _performRoamStep() async {
    if (!_roamingEnabled || _currentState != CharacterState.idle) {
      _scheduleRoam();
      return;
    }
    final dx = (_random.nextDouble() * 0.7) + 0.15;
    final dy = (_random.nextDouble() * 0.6) + 0.2;
    final dest = Offset(dx, dy);
    final distance = (dest - position).distance;
    if (distance < 0.12) {
      _scheduleRoam();
      return;
    }
    final run = _random.nextDouble() < 0.3;
    await moveTo(dest, run: run);
    _scheduleRoam();
  }

  Future<void> moveTo(
    Offset destination, {
    bool run = false,
    Duration? duration,
  }) {
    _cancelMovement();
    _movementStart = position;
    _movementDestination = _normalize(destination);
    _movementDuration = duration ??
        _durationForDistance(
          (_movementDestination - _movementStart).distance,
          run: run,
        );
    _movementElapsed = Duration.zero;
    _currentState = run ? CharacterState.running : CharacterState.walking;
    if (_movementDestination.dx != _movementStart.dx) {
      _facingLeft = _movementDestination.dx < _movementStart.dx;
    }

    final completer = Completer<void>();
    _movementCompleter = completer;
    notifyListeners();

    if (_movementDuration <= Duration.zero ||
        _movementStart == _movementDestination) {
      _finishMovement();
    } else {
      _movementTimer = Timer.periodic(_movementFrame, _advanceMovement);
    }
    return completer.future;
  }

  void stopMovement({bool returnToIdle = true}) {
    _cancelMovement();
    if (returnToIdle) {
      _currentState = CharacterState.idle;
    }
    notifyListeners();
    _scheduleRoam();
  }

  void speak(String message, {CharacterState state = CharacterState.talking}) {
    setState(state, speechMessage: message);
  }

  void celebrate() {
    _consecutiveMistakes = 0;
    setState(
      CharacterState.celebrating,
      speechMessage: 'برافو عليك يا بطل! إجابة صح وممتازة! 🌟',
    );
  }

  void reportMistake() {
    _consecutiveMistakes++;
    if (_consecutiveMistakes >= 2) {
      setState(
        CharacterState.encouraging,
        speechMessage:
            'ولا يهمك يا بطل، الغلط بيعلّمنا. يلا نفهمها سوا خطوة خطوة ❤️',
      );
    } else {
      setState(
        CharacterState.thinking,
        speechMessage: 'قريبة أوي! فكّر فيها تاني بهدوء كده 🤔',
      );
    }
  }

  void provideHint(String hintText) {
    setState(
      CharacterState.pointingRight,
      speechMessage: hintText,
    );
  }

  void startThinking({String? speechMessage}) {
    setState(
      CharacterState.thinking,
      speechMessage: speechMessage ?? 'ثانية واحدة، بفكّر معاك... 🤔',
    );
  }

  void pointAt(Offset target, {String? speech}) {
    _cancelMovement();
    _pointingTarget = _normalize(target);
    _facingLeft = _pointingTarget.dx < position.dx;
    _currentState = _facingLeft
        ? CharacterState.pointingLeft
        : CharacterState.pointingRight;
    if (speech != null) {
      _currentSpeech = speech;
    }
    notifyListeners();
    _scheduleRoam();
  }

  void resetToIdle() {
    setState(
      CharacterState.idle,
      speechMessage: 'أنا معاك في أي وقت يا بطل 😊',
    );
  }

  @override
  void dispose() {
    _roamTimer?.cancel();
    _roamTimer = null;
    _cancelMovement();
    _position.dispose();
    super.dispose();
  }

  void _advanceMovement(Timer timer) {
    _movementElapsed += _movementFrame;
    final progress =
        (_movementElapsed.inMicroseconds / _movementDuration.inMicroseconds)
            .clamp(0.0, 1.0)
            .toDouble();
    final easedProgress = Curves.easeInOutCubic.transform(progress);
    _position.value = Offset.lerp(
      _movementStart,
      _movementDestination,
      easedProgress,
    )!;

    if (progress >= 1) {
      _finishMovement();
    }
  }

  void _finishMovement() {
    _movementTimer?.cancel();
    _movementTimer = null;
    _position.value = _movementDestination;
    _currentState = CharacterState.idle;
    notifyListeners();
    _completeMovement();
    _scheduleRoam();
  }

  void _cancelMovement() {
    _movementTimer?.cancel();
    _movementTimer = null;
    _completeMovement();
  }

  void _completeMovement() {
    final completer = _movementCompleter;
    _movementCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  Duration _durationForDistance(double distance, {required bool run}) {
    final speed = run ? 0.9 : 0.48;
    final milliseconds = (distance / speed * 1000).round();
    return Duration(milliseconds: milliseconds.clamp(250, 2200).toInt());
  }

  Offset _normalize(Offset value) => Offset(
        value.dx.clamp(0.0, 1.0).toDouble(),
        value.dy.clamp(0.0, 1.0).toDouble(),
      );
}

typedef CharacterController = MascotAnimationController;
