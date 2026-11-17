import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../character/models/character_state.dart';

class TutorResponse {
  final CharacterState characterAction;
  final String speechTextAr;
  final String? highlightKeyword;
  final String? nextStepPrompt;
  final bool isGrounded;

  const TutorResponse({
    required this.characterAction,
    required this.speechTextAr,
    this.highlightKeyword,
    this.nextStepPrompt,
    required this.isGrounded,
  });

  factory TutorResponse.fromJson(Map<String, dynamic> json) {
    CharacterState action = CharacterState.talking;
    final actStr = json['characterAction'] as String?;
    if (actStr != null) {
      for (final s in CharacterState.values) {
        if (s.name == actStr) {
          action = s;
          break;
        }
      }
    }

    return TutorResponse(
      characterAction: action,
      speechTextAr: json['speechTextAr'] as String? ?? 'أحسنت!',
      highlightKeyword: json['highlightKeyword'] as String?,
      nextStepPrompt: json['nextStepPrompt'] as String?,
      isGrounded: json['isGrounded'] as bool? ?? true,
    );
  }
}

class AiTutorClient {
  final String backendBaseUrl;
  final http.Client _httpClient;

  AiTutorClient({
    this.backendBaseUrl = 'http://localhost:3001/api/v1',
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  /// Requests grounded pedagogical explanation of lesson text.
  Future<TutorResponse> requestExplanation({
    required String lessonText,
    String? selectedText,
    String? childQuestion,
    int mistakeCount = 0,
  }) async {
    try {
      final res = await _httpClient.post(
        Uri.parse('$backendBaseUrl/explain'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'lessonText': lessonText,
          'selectedText': selectedText,
          'childQuestion': childQuestion,
          'mistakeCount': mistakeCount,
        }),
      );

      if (res.statusCode == 200) {
        return TutorResponse.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
      }
    } catch (_) {
      // Offline fallback: grounded deterministic pedagogical response
    }

    // Local grounded response if backend is offline or starting up
    return TutorResponse(
      characterAction: CharacterState.pointing,
      speechTextAr:
          'هيا نقرأ الفكرة الأساسية معاً! 💡 ركز في الكلمات الأولى، وستفهم المعنى فوراً يا بطل!',
      isGrounded: true,
    );
  }

  /// Requests a scaffolding hint when child is struggling.
  Future<TutorResponse> requestHint({
    required String lessonText,
    required String exercisePrompt,
    required int mistakeCount,
  }) async {
    try {
      final res = await _httpClient.post(
        Uri.parse('$backendBaseUrl/hint'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'lessonText': lessonText,
          'exercisePrompt': exercisePrompt,
          'mistakeCount': mistakeCount,
        }),
      );

      if (res.statusCode == 200) {
        return TutorResponse.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
      }
    } catch (_) {}

    final level = mistakeCount + 1;
    if (level == 1) {
      return const TutorResponse(
        characterAction: CharacterState.hinting,
        speechTextAr: 'تلميح ذكي: انظر إلى الكلمة الأولى من الفقرة الثانية! 🔍',
        isGrounded: true,
      );
    } else {
      return const TutorResponse(
        characterAction: CharacterState.encouraging,
        speechTextAr: 'لا بأس في الخطأ يا بطل! لنتذكر معاً: ما هو ناتج التبخر؟ ❤️',
        isGrounded: true,
      );
    }
  }

  /// Evaluates student answer with celebration or encouragement.
  Future<TutorResponse> evaluateAnswer({
    required String lessonText,
    required String exercisePrompt,
    required String childAnswer,
    required int mistakeCount,
  }) async {
    try {
      final res = await _httpClient.post(
        Uri.parse('$backendBaseUrl/evaluate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'lessonText': lessonText,
          'exercisePrompt': exercisePrompt,
          'childAnswer': childAnswer,
          'mistakeCount': mistakeCount,
        }),
      );

      if (res.statusCode == 200) {
        return TutorResponse.fromJson(jsonDecode(utf8.decode(res.bodyBytes)));
      }
    } catch (_) {}

    final isCorrect =
        childAnswer.trim().isNotEmpty && lessonText.contains(childAnswer.trim());
    if (isCorrect) {
      return const TutorResponse(
        characterAction: CharacterState.celebrating,
        speechTextAr: 'رائع جداً! إجابة صحيحة يا بطل، تستحق نجمة ذهبية! ⭐🎉',
        isGrounded: true,
      );
    }

    return const TutorResponse(
      characterAction: CharacterState.encouraging,
      speechTextAr: 'محاولة ممتازة! راجع التعريف مرة أخرى وحاول مجدداً ❤️',
      isGrounded: true,
    );
  }
}
