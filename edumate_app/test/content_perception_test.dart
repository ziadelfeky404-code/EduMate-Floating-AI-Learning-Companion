import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:edumate_app/features/perception/services/content_perception_service.dart';
import 'package:edumate_app/features/perception/services/content_recognition_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'package:edumate_app/features/perception/services/pdf_extractor.dart';

void main() {
  group('ContentRecognitionService', () {
    late _FakePdfReader pdfReader;
    late _FakeImageRecognizer imageRecognizer;
    late ContentRecognitionService service;

    setUp(() {
      pdfReader = _FakePdfReader('عنوان الدرس\nالنص المستخرج');
      imageRecognizer = _FakeImageRecognizer('السطر الأول\nالسطر الثاني');
      service = ContentRecognitionService(
        pdfReader: pdfReader,
        imageRecognizer: imageRecognizer,
      );
    });

    test('extracts PDF text in reading order and makes it current content',
        () async {
      final lesson = await service.extractPdf(
        fileName: 'lesson.pdf',
        bytes: Uint8List.fromList([1, 2]),
      );

      expect(lesson.title, 'lesson.pdf');
      expect(lesson.fullText, 'عنوان الدرس\nالنص المستخرج');
      expect(lesson.blocks.map((block) => block.text), [
        'عنوان الدرس',
        'النص المستخرج',
      ]);
      expect(service.currentContent, same(lesson));
    });

    test('returns an actionable error for image-only PDFs', () async {
      pdfReader.text = '';

      await expectLater(
        service.extractPdf(
          fileName: 'scan.pdf',
          bytes: Uint8List.fromList([1]),
        ),
        throwsA(
          isA<ContentRecognitionException>().having(
            (error) => error.message,
            'message',
            contains('no selectable text'),
          ),
        ),
      );
    });

    test('uses Arabic and English OCR and preserves OCR line order', () async {
      final lesson = await service.recognizeImage(
        fileName: 'worksheet.jpg',
        bytes: Uint8List.fromList([3, 4]),
      );

      expect(imageRecognizer.language, 'ara+eng');
      expect(lesson.blocks.map((block) => block.text), [
        'السطر الأول',
        'السطر الثاني',
      ]);
    });

    test('never captures screen without explicit consent', () async {
      final captureProvider = _FakeScreenCaptureProvider();
      final protectedService = ContentRecognitionService(
        pdfReader: pdfReader,
        imageRecognizer: imageRecognizer,
        screenCaptureProvider: captureProvider,
      );

      await expectLater(
        protectedService.captureScreenRegion(
          userExplicitConsentGranted: false,
        ),
        throwsA(isA<ContentRecognitionException>()),
      );
      expect(captureProvider.captureCount, 0);
    });

    test('captures one selected region only after consent and OCRs it',
        () async {
      final captureProvider = _FakeScreenCaptureProvider();
      final captureService = ContentRecognitionService(
        pdfReader: pdfReader,
        imageRecognizer: imageRecognizer,
        screenCaptureProvider: captureProvider,
      );

      final lesson = await captureService.captureScreenRegion(
        userExplicitConsentGranted: true,
      );

      expect(captureProvider.captureCount, 1);
      expect(lesson.fullText, 'السطر الأول\nالسطر الثاني');
    });

    test('reports unsupported screen capture instead of fabricating content',
        () async {
      await expectLater(
        service.captureScreenRegion(userExplicitConsentGranted: true),
        throwsA(
          isA<ContentRecognitionException>().having(
            (error) => error.message,
            'message',
            contains('not supported'),
          ),
        ),
      );
    });

    test('accessible text requires consent and reports unavailable providers',
        () async {
      await expectLater(
        service.extractAccessibleText(userExplicitConsentGranted: false),
        throwsA(isA<ContentRecognitionException>()),
      );
      await expectLater(
        service.extractAccessibleText(userExplicitConsentGranted: true),
        throwsA(
          isA<ContentRecognitionException>().having(
            (error) => error.message,
            'message',
            contains('does not provide accessible text'),
          ),
        ),
      );
    });

    test('uses accessible text only through an injected provider after consent',
        () async {
      final provider = _FakeAccessibleTextProvider();
      final accessibleService = ContentRecognitionService(
        pdfReader: pdfReader,
        imageRecognizer: imageRecognizer,
        accessibleTextProvider: provider,
      );

      final lesson = await accessibleService.extractAccessibleText(
        userExplicitConsentGranted: true,
      );

      expect(provider.readCount, 1);
      expect(lesson.fullText, 'permitted selected text');
    });

    test('clearContent removes extracted lesson text', () async {
      await service.extractPdf(
        fileName: 'lesson.pdf',
        bytes: Uint8List.fromList([1]),
      );

      service.clearContent();

      expect(service.currentContent, isNull);
    });
  });

  test('continuous screen recording is disabled by default', () {
    expect(ContentPerceptionService().isContinuousRecordingActive, isFalse);
  });

  test('extracts selectable text from real PDF bytes', () async {
    final document = PdfDocument();
    document.pages.add().graphics.drawString(
          'A real lesson paragraph',
          PdfStandardFont(PdfFontFamily.helvetica, 12),
          bounds: Rect.fromLTWH(0, 0, 500, 30),
        );
    final bytes = document.saveSync();
    document.dispose();

    final text = await SyncfusionPdfDocumentReader().extractText(
      Uint8List.fromList(bytes),
    );

    expect(text, contains('A real lesson paragraph'));
  });
}

class _FakePdfReader implements PdfDocumentReader {
  String text;

  _FakePdfReader(this.text);

  @override
  Future<String> extractText(Uint8List pdfBytes) async => text;
}

class _FakeImageRecognizer implements ImageTextRecognizer {
  final String text;
  String? language;

  _FakeImageRecognizer(this.text);

  @override
  bool get isAvailable => true;

  @override
  Future<String> recognize(
    Uint8List imageBytes, {
    required String language,
    required String fileName,
  }) async {
    this.language = language;
    return text;
  }
}

class _FakeScreenCaptureProvider implements ScreenRegionCaptureProvider {
  int captureCount = 0;

  @override
  Future<Uint8List> captureSelectedRegion() async {
    captureCount++;
    return Uint8List.fromList([5]);
  }
}

class _FakeAccessibleTextProvider implements AccessibleTextProvider {
  int readCount = 0;

  @override
  Future<String> readSelectedText() async {
    readCount++;
    return 'permitted selected text';
  }
}
