import 'dart:typed_data';

import '../models/lesson_content.dart';
import 'content_recognition_service.dart';
import 'image_ocr_extractor.dart';
import 'pdf_extractor.dart';
import 'screen_region_capture.dart';

class ContentPerceptionService {
  final ContentRecognitionService _recognitionService;

  ContentPerceptionService({ContentRecognitionService? recognitionService})
      : _recognitionService = recognitionService ??
            ContentRecognitionService(
              pdfReader: SyncfusionPdfDocumentReader(),
              imageRecognizer: TesseractImageTextRecognizer(),
              screenCaptureProvider: createScreenRegionCaptureProvider(),
            );

  bool get isContinuousRecordingActive => false;
  LessonContent? get currentLessonContent => _recognitionService.currentContent;
  bool get canCaptureScreenRegion => _recognitionService.canCaptureScreenRegion;
  bool get canReadAccessibleText => _recognitionService.canReadAccessibleText;

  Future<LessonContent> extractPdf({
    required String fileName,
    required Uint8List bytes,
  }) =>
      _recognitionService.extractPdf(fileName: fileName, bytes: bytes);

  Future<LessonContent> extractPlainText({
    required String fileName,
    required Uint8List bytes,
  }) =>
      _recognitionService.extractPlainText(fileName: fileName, bytes: bytes);

  Future<LessonContent> extractImage({
    required String fileName,
    required Uint8List bytes,
  }) =>
      _recognitionService.recognizeImage(fileName: fileName, bytes: bytes);

  Future<LessonContent> captureAndExtractScreenContent({
    required bool userExplicitConsentGranted,
  }) =>
      _recognitionService.captureScreenRegion(
        userExplicitConsentGranted: userExplicitConsentGranted,
      );

  Future<LessonContent> extractAccessibleText({
    required bool userExplicitConsentGranted,
  }) =>
      _recognitionService.extractAccessibleText(
        userExplicitConsentGranted: userExplicitConsentGranted,
      );

  void clearExtractedContent() => _recognitionService.clearContent();
}
