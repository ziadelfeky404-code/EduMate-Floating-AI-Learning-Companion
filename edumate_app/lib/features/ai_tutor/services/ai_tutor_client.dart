import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../character/models/character_state.dart';

class TutorServiceException implements Exception {
  final String message;

  const TutorServiceException(this.message);

  @override
  String toString() => message;
}

class TutorResponse {
  final CharacterState characterAction;
  final String speechTextAr;
  final String captionText;
  final String? targetElement;
  final String explanation;
  final int assistanceLevel;
  final bool requiresUserAction;
  final bool isOutOfScope;

  const TutorResponse({
    required this.characterAction,
    required this.speechTextAr,
    required this.captionText,
    required this.targetElement,
    required this.explanation,
    required this.assistanceLevel,
    required this.requiresUserAction,
    required this.isOutOfScope,
  });

  bool get isGrounded => !isOutOfScope;

  factory TutorResponse.fromJson(Map<String, dynamic> json) {
    final animation =
        json['mascot_animation'] as String? ?? json['characterAction'] as String?;
    final speech =
        json['speech_text'] as String? ?? json['speechTextAr'] as String?;
    if (animation == null || speech == null || speech.trim().isEmpty) {
      throw const FormatException('Tutor response is missing required text.');
    }

    final state = CharacterState.tryParse(animation);
    if (state == null) {
      throw const FormatException('Tutor response has an unknown animation.');
    }

    final level = json['assistance_level'] as int? ?? 1;
    if (level < 0 || level > 4) {
      throw const FormatException('Tutor response has an invalid help level.');
    }
    final caption = json['caption_text'] as String? ?? speech;
    final explanation = json['explanation'] as String? ?? caption;
    final targetElement = json['target_element'] as String?;
    final outOfScope =
        json['is_out_of_scope'] as bool? ?? !(json['isGrounded'] as bool? ?? true);

    return TutorResponse(
      characterAction: state,
      speechTextAr: speech,
      captionText: caption,
      targetElement: targetElement,
      explanation: explanation,
      assistanceLevel: level,
      requiresUserAction: json['requires_user_action'] as bool? ?? false,
      isOutOfScope: outOfScope,
    );
  }
}

class AiTutorClient {
  static const _configuredBaseUrl = String.fromEnvironment(
    'EDUMATE_BACKEND_URL',
  );

  final String backendBaseUrl;
  final http.Client _httpClient;

  AiTutorClient({
    String? backendBaseUrl,
    http.Client? httpClient,
  })  : backendBaseUrl = (backendBaseUrl ?? _defaultBaseUrl).replaceFirst(
          RegExp(r'/$'),
          '',
        ),
        _httpClient = httpClient ?? http.Client();

  static String get _defaultBaseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3001/api/v1';
    }
    return 'http://localhost:3001/api/v1';
  }

  void close() => _httpClient.close();

  Future<TutorResponse> requestExplanation({
    required String lessonText,
    String? selectedText,
    String? childQuestion,
    int mistakeCount = 0,
    int learningLevel = 2,
  }) {
    return _request({
      'task': childQuestion == null ? 'explain' : 'ask',
      'lesson_text': lessonText,
      'selected_text': selectedText,
      'child_question': childQuestion,
      'mistake_count': mistakeCount,
      'learning_level': learningLevel,
    });
  }

  Future<TutorResponse> requestHint({
    required String lessonText,
    required String exercisePrompt,
    required int mistakeCount,
    int learningLevel = 2,
  }) {
    return _request({
      'task': 'hint',
      'lesson_text': lessonText,
      'exercise_prompt': exercisePrompt,
      'mistake_count': mistakeCount,
      'learning_level': learningLevel,
    });
  }

  Future<TutorResponse> evaluateAnswer({
    required String lessonText,
    required String exercisePrompt,
    required String childAnswer,
    required int mistakeCount,
    int learningLevel = 2,
  }) {
    return _request({
      'task': 'evaluate',
      'lesson_text': lessonText,
      'exercise_prompt': exercisePrompt,
      'child_answer': childAnswer,
      'mistake_count': mistakeCount,
      'learning_level': learningLevel,
    });
  }

  static String _messageForStatus(int status) {
    switch (status) {
      case 400:
        return 'تعذّر فهم الطلب. جرّب إعادة كتابة السؤال بوضوح.';
      case 429:
        return 'المساعد مشغول الآن. انتظر قليلاً ثم حاول مجدداً.';
      case 502:
        return 'المساعد لم يتمكن من الإجابة الآن. حاول مرة أخرى.';
      case 503:
        return 'خدمة المساعد غير جاهزة الآن. تأكد من تشغيل الخادم.';
      default:
        return 'تعذّر إكمال الطلب. حاول مرة أخرى.';
    }
  }

  Future<TutorResponse> _request(Map<String, Object?> body) async {
    late final http.Response response;
    final requestBody = Map<String, Object?>.from(body);
    // The backend validates optional fields with Zod's .optional(), which
    // rejects explicit nulls. Omit them instead of sending null.
    requestBody.removeWhere((_, value) => value == null);
    final mistakes = requestBody['mistake_count'];
    if (mistakes is int) {
      requestBody['mistake_count'] = mistakes.clamp(0, 20);
    }
    try {
      response = await _httpClient
          .post(
            Uri.parse('$backendBaseUrl/tutor/respond'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(requestBody),
          )
          // The backend may retry a temporarily overloaded provider, so the
          // client has to wait a little longer than a single provider call.
          .timeout(const Duration(seconds: 35));
    } on TimeoutException {
      throw const TutorServiceException(
        'تعذّر الاتصال بالمساعد. حاول مرة أخرى بعد قليل.',
      );
    } on http.ClientException {
      throw const TutorServiceException(
        'المساعد غير متصل الآن. تحقق من اتصالك بالخادم.',
      );
    } on Exception {
      throw const TutorServiceException(
        'تعذّر الاتصال بالمساعد. تحقق من عنوان الخادم وحاول مرة أخرى.',
      );
    }

    if (response.statusCode != 200) {
      throw TutorServiceException(_messageForStatus(response.statusCode));
    }

    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Tutor response must be a JSON object.');
      }
      return TutorResponse.fromJson(decoded);
    } on FormatException {
      throw const TutorServiceException(
        'وصل رد غير صالح من خدمة المساعد.',
      );
    } on TypeError {
      throw const TutorServiceException(
        'وصل رد غير مكتمل من خدمة المساعد.',
      );
    }
  }
}
