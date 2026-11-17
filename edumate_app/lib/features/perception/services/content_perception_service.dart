import '../models/lesson_content.dart';

class ContentPerceptionService {
  bool _isContinuousRecordingActive = false;

  /// Safety guardrail getter: EduMate strictly rejects passive background screen recording.
  bool get isContinuousRecordingActive => _isContinuousRecordingActive;

  /// User-initiated screen capture and extraction.
  /// Strictly requires user permission confirmation.
  Future<LessonContent?> captureAndExtractScreenContent({
    required bool userExplicitConsentGranted,
  }) async {
    if (!userExplicitConsentGranted) {
      throw StateError(
        'Privacy Guardrail: Cannot capture screen without explicit user consent.',
      );
    }

    // In a live OS environment:
    // Android: Invokes MediaProjectionManager via MethodChannel for single-frame snapshot.
    // Windows: Invokes Desktop Duplication / Graphics Capture API via C++ runner.
    // Here we return a well-formed educational sample content representing scanned textbook text.
    await Future.delayed(const Duration(milliseconds: 600));

    return LessonContent.sample();
  }

  /// Extracts text from PDF educational documents
  Future<LessonContent> extractFromPdfDocument(String pdfPath) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return LessonContent(
      title: 'كتاب القراءة المنهجي: درس النباتات',
      fullText:
          'تحتاج النباتات إلى ثلاثة أشياء أساسية للنمو: ضوء الشمس، والماء، والتربة الصالحة. تقوم الأوراق بصنع الغذاء في عملية تسمى البناء الضوئي.',
      blocks: const [
        LessonBlock(text: 'ضوء الشمس: يمد النبات بالطاقة اللازمة'),
        LessonBlock(text: 'الماء: ينقل الأملاح من الجذور إلى الأوراق'),
        LessonBlock(text: 'البناء الضوئي: عملية صنع الغذاء في الورقة الخضراء'),
      ],
      capturedAt: DateTime.now(),
      isUserPermissionGranted: true,
    );
  }
}
