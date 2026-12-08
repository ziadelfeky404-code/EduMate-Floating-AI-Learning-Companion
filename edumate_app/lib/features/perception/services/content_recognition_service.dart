import 'dart:convert';
import 'dart:typed_data';

import '../models/lesson_content.dart';

abstract interface class PdfDocumentReader {
  Future<String> extractText(Uint8List pdfBytes);
}

abstract interface class ImageTextRecognizer {
  bool get isAvailable;

  Future<String> recognize(
    Uint8List imageBytes, {
    required String language,
    required String fileName,
  });
}

abstract interface class ScreenRegionCaptureProvider {
  /// Must capture one user-selected region after the operating system grants
  /// permission. Implementations must not start background monitoring.
  Future<Uint8List> captureSelectedRegion();
}

abstract interface class AccessibleTextProvider {
  Future<String> readSelectedText();
}

/// Removes bidi control characters (a common cause of "mirrored" extracted
/// text), normalises Arabic presentation forms, collapses layout whitespace
/// and drops the stray empty lines produced by `layoutText` extraction.
String normalizeRecognizedText(String text) {
  final withoutBidi = text.replaceAll(
    RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069\uFEFF]'),
    '',
  );
  // keepDiacritics: some Arabic texts rely on them; we only collapse spacing.
  return withoutBidi
      .replaceAll('\u00A0', ' ')
      .split(RegExp(r'\r?\n'))
      .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
      .where((line) => line.isNotEmpty)
      .join('\n');
}

class ContentRecognitionException implements Exception {
  final String message;

  const ContentRecognitionException(this.message);

  @override
  String toString() => message;
}

class ContentRecognitionService {
  final PdfDocumentReader pdfReader;
  final ImageTextRecognizer imageRecognizer;
  final ScreenRegionCaptureProvider? screenCaptureProvider;
  final AccessibleTextProvider? accessibleTextProvider;

  LessonContent? _currentContent;

  ContentRecognitionService({
    required this.pdfReader,
    required this.imageRecognizer,
    this.screenCaptureProvider,
    this.accessibleTextProvider,
  });

  LessonContent? get currentContent => _currentContent;
  bool get canCaptureScreenRegion =>
      screenCaptureProvider != null && imageRecognizer.isAvailable;
  bool get canReadAccessibleText => accessibleTextProvider != null;

  Future<LessonContent> extractPdf({
    required String fileName,
    required Uint8List bytes,
  }) async {
    _requireNonEmpty(bytes, 'The selected PDF is empty.');
    final text = await pdfReader.extractText(bytes);
    if (text.trim().isEmpty) {
      throw const ContentRecognitionException(
        'This PDF contains no selectable text. Export a page as an image and '
        'use image recognition instead.',
      );
    }
    return _setContent(
      title: fileName,
      text: text,
      isPermissionGranted: true,
    );
  }

  Future<LessonContent> extractPlainText({
    required String fileName,
    required Uint8List bytes,
  }) async {
    _requireNonEmpty(bytes, 'The selected file is empty.');
    String text;
    try {
      text = utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      text = String.fromCharCodes(bytes);
    }
    final normalized = normalizeRecognizedText(text);
    if (normalized.trim().isEmpty) {
      throw const ContentRecognitionException(
        'No readable text was found in this file.',
      );
    }
    return _setContent(
      title: fileName,
      text: normalized,
      isPermissionGranted: true,
    );
  }

  Future<LessonContent> recognizeImage({
    required String fileName,
    required Uint8List bytes,
    String language = 'ara+eng',
  }) async {
    if (!imageRecognizer.isAvailable) {
      throw const ContentRecognitionException(
        'Image OCR is not supported on this platform. You can use a PDF '
        'with selectable text instead.',
      );
    }
    _requireNonEmpty(bytes, 'The selected image is empty.');
    final text = await imageRecognizer.recognize(
      bytes,
      language: language,
      fileName: fileName,
    );
    if (text.trim().isEmpty) {
      throw const ContentRecognitionException(
        'No readable text was found in this image. Try a clearer, well-lit '
        'image with the text in focus.',
      );
    }
    return _setContent(
      title: fileName,
      text: text,
      isPermissionGranted: true,
    );
  }

  Future<LessonContent> captureScreenRegion({
    required bool userExplicitConsentGranted,
  }) async {
    if (!userExplicitConsentGranted) {
      throw const ContentRecognitionException(
        'Screen capture was cancelled because permission was not granted.',
      );
    }
    if (!imageRecognizer.isAvailable) {
      throw const ContentRecognitionException(
        'Screen-region text recognition is not supported on this platform.',
      );
    }
    final provider = screenCaptureProvider;
    if (provider == null) {
      throw const ContentRecognitionException(
        'Screen-region capture is not supported on this platform. You can '
        'select an image or PDF instead.',
      );
    }
    final bytes = await provider.captureSelectedRegion();
    return recognizeImage(
      fileName: 'Selected screen region',
      bytes: bytes,
    );
  }

  Future<LessonContent> extractAccessibleText({
    required bool userExplicitConsentGranted,
  }) async {
    if (!userExplicitConsentGranted) {
      throw const ContentRecognitionException(
        'Accessible text was not read because permission was not granted.',
      );
    }
    final provider = accessibleTextProvider;
    if (provider == null) {
      throw const ContentRecognitionException(
        'This application or platform does not provide accessible text. '
        'You can select a PDF or image instead.',
      );
    }
    final text = await provider.readSelectedText();
    if (text.trim().isEmpty) {
      throw const ContentRecognitionException(
        'The selected application did not provide readable text.',
      );
    }
    return _setContent(
      title: 'Selected accessible text',
      text: text,
      isPermissionGranted: true,
    );
  }

  void clearContent() {
    _currentContent = null;
  }

  LessonContent _setContent({
    required String title,
    required String text,
    required bool isPermissionGranted,
  }) {
    final cleanText = normalizeRecognizedText(text);
    final lines = cleanText
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);

    List<LessonBlock> blocks;
    if (lines.length <= 60) {
      // Preserve one block per extracted line so callers can select a specific
      // sentence or line (and existing behaviour/tests remain stable).
      blocks = lines
          .map((line) => LessonBlock(text: line))
          .toList(growable: false);
    } else {
      // Very large PDFs produced hundreds of chips and froze the UI. Group
      // lines into readable chunks while keeping a cap on widget count.
      final chunked = <LessonBlock>[];
      var current = '';
      for (final line in lines) {
        final candidate = current.isEmpty ? line : '$current $line';
        if (candidate.length <= 180 || current.isEmpty) {
          current = candidate;
        } else {
          chunked.add(LessonBlock(text: current));
          current = line;
        }
        if (chunked.length >= 50) {
          current = '';
          break;
        }
      }
      if (current.isNotEmpty && chunked.length < 50) {
        chunked.add(LessonBlock(text: current));
      }
      blocks = chunked;
    }

    final content = LessonContent(
      title: title,
      fullText: cleanText,
      blocks: blocks,
      capturedAt: DateTime.now(),
      isUserPermissionGranted: isPermissionGranted,
    );
    _currentContent = content;
    return content;
  }

  void _requireNonEmpty(Uint8List bytes, String message) {
    if (bytes.isEmpty) throw ContentRecognitionException(message);
  }
}
