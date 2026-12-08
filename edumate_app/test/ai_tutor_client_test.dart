import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:edumate_app/features/ai_tutor/services/ai_tutor_client.dart';
import 'package:edumate_app/features/character/models/character_state.dart';

void main() {
  const responseBody = {
    'speech_text': 'الماء يصعد كبخار.',
    'caption_text': 'تسخن الشمس الماء، فيصعد بخاره.',
    'mascot_animation': 'pointing_right',
    'assistance_level': 2,
    'target_element': 'بخار الماء',
    'explanation': 'يصبح الماء بخاراً عندما يسخن.',
    'requires_user_action': true,
    'is_out_of_scope': false,
  };

  test('parses the structured tutor response contract', () {
    final response = TutorResponse.fromJson(responseBody);

    expect(response.characterAction, CharacterState.pointingRight);
    expect(response.speechTextAr, 'الماء يصعد كبخار.');
    expect(response.captionText, 'تسخن الشمس الماء، فيصعد بخاره.');
    expect(response.assistanceLevel, 2);
    expect(response.targetElement, 'بخار الماء');
    expect(response.isGrounded, isTrue);
  });

  test('posts lesson context and learning level to the backend', () async {
    final client = AiTutorClient(
      backendBaseUrl: 'https://tutor.example/api/v1',
      httpClient: MockClient((request) async {
        expect(
          request.url.toString(),
          'https://tutor.example/api/v1/tutor/respond',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['task'], 'ask');
        expect(body['lesson_text'], 'نص الدرس');
        expect(body['child_question'], 'ما الفكرة؟');
        expect(body['learning_level'], 1);
        expect(body['mistake_count'], 20);
        expect(body.containsKey('api_key'), isFalse);
        return http.Response(
          jsonEncode(responseBody),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final response = await client.requestExplanation(
      lessonText: 'نص الدرس',
      childQuestion: 'ما الفكرة؟',
      mistakeCount: 99,
      learningLevel: 1,
    );
    expect(response.characterAction, CharacterState.pointingRight);
  });

  test('omits null optional fields so strict backend validation accepts it',
      () async {
    final client = AiTutorClient(
      backendBaseUrl: 'https://tutor.example/api/v1',
      httpClient: MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body.containsKey('selected_text'), isFalse);
        expect(body.containsKey('child_question'), isFalse);
        expect(body['task'], 'explain');
        return http.Response(
          jsonEncode(responseBody),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final response = await client.requestExplanation(lessonText: 'نص الدرس');
    expect(response.characterAction, CharacterState.pointingRight);
  });

  test('surfaces backend errors instead of fabricating an offline answer',
      () async {
    final client = AiTutorClient(
      backendBaseUrl: 'https://tutor.example/api/v1',
      httpClient: MockClient(
        (_) async => http.Response('{"error":"unavailable"}', 503),
      ),
    );

    await expectLater(
      client.requestExplanation(lessonText: 'نص الدرس'),
      throwsA(
        isA<TutorServiceException>().having(
          (error) => error.message,
          'message',
          contains('غير جاهزة'),
        ),
      ),
    );
  });

  test('gives a provider failure its own message', () async {
    final client = AiTutorClient(
      backendBaseUrl: 'https://tutor.example/api/v1',
      httpClient: MockClient(
        (_) async => http.Response('{"error":"provider failed"}', 502),
      ),
    );

    await expectLater(
      client.requestExplanation(lessonText: 'نص الدرس'),
      throwsA(
        isA<TutorServiceException>().having(
          (error) => error.message,
          'message',
          contains('لم يتمكن من الإجابة'),
        ),
      ),
    );
  });
}
