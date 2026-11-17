import 'package:flutter_test/flutter_test.dart';
import 'package:edumate_app/features/character/controllers/character_controller.dart';
import 'package:edumate_app/features/character/models/character_state.dart';

void main() {
  group('CharacterController Behavior State Machine Tests', () {
    late CharacterController controller;

    setUp(() {
      controller = CharacterController();
    });

    test('Initial state is idle with friendly welcome message', () {
      expect(controller.currentState, CharacterState.idle);
      expect(controller.consecutiveMistakes, 0);
      expect(controller.currentSpeech, contains('أهلاً'));
    });

    test('Transitions through all 9 character behaviors correctly', () {
      for (final state in CharacterState.values) {
        controller.setState(state);
        expect(controller.currentState, state);
      }
    });

    test('Celebration resets consecutive mistakes to 0 and speaks praise', () {
      controller.reportMistake();
      expect(controller.consecutiveMistakes, 1);

      controller.celebrate();
      expect(controller.consecutiveMistakes, 0);
      expect(controller.currentState, CharacterState.celebrating);
      expect(controller.currentSpeech, contains('أحسنت'));
    });

    test('Repeated mistakes trigger encouraging empathetic state on 2+ errors', () {
      // First mistake: thinking state
      controller.reportMistake();
      expect(controller.consecutiveMistakes, 1);
      expect(controller.currentState, CharacterState.thinking);

      // Second mistake: encouraging state
      controller.reportMistake();
      expect(controller.consecutiveMistakes, 2);
      expect(controller.currentState, CharacterState.encouraging);
      expect(controller.currentSpeech, contains('لا تحزن'));
    });

    test('Hinting state provides progressive hint text', () {
      controller.provideHint('تلميح: انظر للسطر الأول');
      expect(controller.currentState, CharacterState.hinting);
      expect(controller.currentSpeech, 'تلميح: انظر للسطر الأول');
    });
  });
}
