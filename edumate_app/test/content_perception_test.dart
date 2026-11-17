import 'package:flutter_test/flutter_test.dart';
import 'package:edumate_app/features/perception/services/content_perception_service.dart';

void main() {
  group('ContentPerceptionService Privacy & Safety Guardrail Tests', () {
    late ContentPerceptionService service;

    setUp(() {
      service = ContentPerceptionService();
    });

    test('Continuous screen recording is strictly disabled by default', () {
      expect(service.isContinuousRecordingActive, false);
    });

    test('Throws StateError if screen capture is attempted without explicit consent', () async {
      expect(
        () => service.captureAndExtractScreenContent(userExplicitConsentGranted: false),
        throwsA(isA<StateError>()),
      );
    });

    test('Successfully extracts structured educational content on explicit user consent', () async {
      final lesson = await service.captureAndExtractScreenContent(userExplicitConsentGranted: true);
      expect(lesson, isNotNull);
      expect(lesson!.title, contains('دورة المياه'));
      expect(lesson.blocks.length, greaterThan(0));
      expect(lesson.isUserPermissionGranted, true);
    });
  });
}
