import 'package:flutter/material.dart';
import '../models/character_state.dart';

class CharacterController extends ChangeNotifier {
  CharacterState _currentState = CharacterState.idle;
  String _currentSpeech = 'أهلاً يا صديقي! أنا مشمش، رفيقك في التعلّم 🌟';
  int _consecutiveMistakes = 0;
  Offset _pointingTarget = const Offset(0.5, 0.5);

  CharacterState get currentState => _currentState;
  String get currentSpeech => _currentSpeech;
  int get consecutiveMistakes => _consecutiveMistakes;
  Offset get pointingTarget => _pointingTarget;

  void setState(CharacterState newState, {String? speechMessage, Offset? target}) {
    _currentState = newState;
    if (speechMessage != null) {
      _currentSpeech = speechMessage;
    }
    if (target != null) {
      _pointingTarget = target;
    }
    notifyListeners();
  }

  void speak(String message, {CharacterState state = CharacterState.talking}) {
    _currentSpeech = message;
    _currentState = state;
    notifyListeners();
  }

  void celebrate() {
    _consecutiveMistakes = 0;
    _currentState = CharacterState.celebrating;
    _currentSpeech = 'أحسنت يا بطل! إجابة صحيحة ورائعة جداً! 🌟🏆🎉';
    notifyListeners();
  }

  void reportMistake() {
    _consecutiveMistakes++;
    if (_consecutiveMistakes >= 2) {
      _currentState = CharacterState.encouraging;
      _currentSpeech = 'لا تحزن أبداً يا بطل! الخطأ خطوة نحو التعلّم. دعنا نقسم الفكرة معاً ❤️';
    } else {
      _currentState = CharacterState.thinking;
      _currentSpeech = 'محاولة جيدة، لكن فكر فيها مرة أخرى بهدوء 🤔';
    }
    notifyListeners();
  }

  void provideHint(String hintText) {
    _currentState = CharacterState.hinting;
    _currentSpeech = hintText;
    notifyListeners();
  }

  void pointAt(Offset target, {String? speech}) {
    _pointingTarget = target;
    _currentState = CharacterState.pointing;
    if (speech != null) {
      _currentSpeech = speech;
    }
    notifyListeners();
  }

  void resetToIdle() {
    _currentState = CharacterState.idle;
    _currentSpeech = 'أنا هنا لمساعدتك دائماً 😊';
    notifyListeners();
  }
}
