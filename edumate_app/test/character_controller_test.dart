import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:edumate_app/features/ai_tutor/services/ai_tutor_client.dart';
import 'package:edumate_app/features/character/controllers/character_controller.dart';
import 'package:edumate_app/features/character/models/character_state.dart';
import 'package:edumate_app/features/character/widgets/mascot_motion_stage.dart';

void main() {
  group('MascotAnimationController', () {
    late MascotAnimationController controller;

    setUp(() {
      controller = MascotAnimationController();
    });

    test('Initial state is idle with friendly welcome message', () {
      expect(controller.currentState, CharacterState.idle);
      expect(controller.consecutiveMistakes, 0);
      expect(controller.currentSpeech, contains('أهلاً'));
      expect(controller.currentSpeech, contains('يا بطل'));
    });

    test('Transitions through all requested animation states', () {
      expect(CharacterState.values, hasLength(10));
      for (var index = 0; index < CharacterState.values.length; index++) {
        final state = CharacterState.values[index];
        controller.setState(state);
        expect(controller.currentState, state);
        expect(state.riveStateValue, index);
      }
    });

    test('Parses the Rive names and legacy backend actions', () {
      expect(
        CharacterState.tryParse('pointing_left'),
        CharacterState.pointingLeft,
      );
      expect(
        CharacterState.tryParse('pointingRight'),
        CharacterState.pointingRight,
      );
      expect(CharacterState.tryParse('pointing'), CharacterState.pointingLeft);
      expect(CharacterState.tryParse('hinting'), CharacterState.pointingRight);
      expect(CharacterState.tryParse('unknown'), isNull);
    });

    test('Tutor responses accept the new directional action names', () {
      final response = TutorResponse.fromJson({
        'characterAction': 'pointing_right',
        'speechTextAr': 'انظر هنا',
      });

      expect(response.characterAction, CharacterState.pointingRight);
      expect(response.speechTextAr, 'انظر هنا');
    });

    test('Celebration resets consecutive mistakes to 0 and speaks praise', () {
      controller.reportMistake();
      expect(controller.consecutiveMistakes, 1);

      controller.celebrate();
      expect(controller.consecutiveMistakes, 0);
      expect(controller.currentState, CharacterState.celebrating);
      expect(controller.currentSpeech, contains('برافو'));
    });

    test('Repeated mistakes trigger encouraging empathetic state on 2+ errors',
        () {
      // First mistake: thinking state
      controller.reportMistake();
      expect(controller.consecutiveMistakes, 1);
      expect(controller.currentState, CharacterState.thinking);

      // Second mistake: encouraging state
      controller.reportMistake();
      expect(controller.consecutiveMistakes, 2);
      expect(controller.currentState, CharacterState.encouraging);
      expect(controller.currentSpeech, contains('ولا يهمك'));
    });

    test('Hints use the right-pointing state and preserve their text', () {
      controller.provideHint('تلميح: انظر للسطر الأول');
      expect(controller.currentState, CharacterState.pointingRight);
      expect(controller.currentSpeech, 'تلميح: انظر للسطر الأول');
    });
  });

  testWidgets('Movement interpolates position and returns to idle', (
    tester,
  ) async {
    final controller = MascotAnimationController();
    final movement = controller.moveTo(
      const Offset(0.9, 0.25),
      duration: const Duration(milliseconds: 330),
    );

    expect(controller.currentState, CharacterState.walking);
    expect(controller.facingLeft, isFalse);
    await tester.pump(const Duration(milliseconds: 165));
    expect(controller.position.dx, greaterThan(0.5));
    expect(controller.position.dx, lessThan(0.9));

    await tester.pump(const Duration(milliseconds: 200));
    await movement;
    expect(controller.position, const Offset(0.9, 0.25));
    expect(controller.currentState, CharacterState.idle);

    controller.dispose();
  });

  testWidgets('Running left updates facing and can be cancelled',
      (tester) async {
    final controller = MascotAnimationController();
    final movement = controller.moveTo(
      const Offset(-1, 0.5),
      run: true,
      duration: const Duration(seconds: 1),
    );

    expect(controller.currentState, CharacterState.running);
    expect(controller.facingLeft, isTrue);
    await tester.pump(const Duration(milliseconds: 165));
    expect(controller.position.dx, lessThan(0.5));

    controller.stopMovement();
    await movement;
    expect(controller.currentState, CharacterState.idle);
    expect(controller.position.dx, greaterThanOrEqualTo(0));
    expect(controller.position.dx, lessThan(0.5));
    controller.dispose();
  });

  test('Pointing chooses a direction relative to the current position', () {
    final controller = MascotAnimationController();

    controller.pointAt(const Offset(0.1, 0.5));
    expect(controller.currentState, CharacterState.pointingLeft);
    expect(controller.facingLeft, isTrue);

    controller.pointAt(const Offset(0.9, 0.5));
    expect(controller.currentState, CharacterState.pointingRight);
    expect(controller.facingLeft, isFalse);
    controller.dispose();
  });

  testWidgets('Tapping the stage moves the mascot toward the selected point', (
    tester,
  ) async {
    final controller = MascotAnimationController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: MascotMotionStage(
              controller: controller,
              width: 300,
              height: 300,
              mascotSize: 80,
              mascotColor: Colors.blue,
              showCaption: false,
              animate: false,
            ),
          ),
        ),
      ),
    );

    await tester.tapAt(const Offset(250, 200));
    await tester.pump();
    expect(controller.currentState, CharacterState.walking);

    await tester.pump(const Duration(seconds: 1));
    expect(controller.position.dx, greaterThan(0.5));
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller.currentState, CharacterState.idle);
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
  });
}
