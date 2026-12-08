import 'package:flutter/foundation.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'content_recognition_service.dart';

/// Runs on a background isolate. Parsing a multi-page PDF is CPU heavy and
/// used to run on the UI isolate, which froze the app (ANR) until Android
/// offered to close it. `layoutText: false` keeps the extracted text in
/// logical reading order so Arabic lines are not mirrored.
String extractPdfTextSync(Uint8List pdfBytes) {
  final document = PdfDocument(inputBytes: pdfBytes);
  try {
    return PdfTextExtractor(document).extractText(layoutText: false);
  } finally {
    document.dispose();
  }
}

/// Post-processes extracted text on the main isolate (cheap string work).
String _cleanExtractedText(String raw) => normalizeRecognizedText(raw);

class SyncfusionPdfDocumentReader implements PdfDocumentReader {
  @override
  Future<String> extractText(Uint8List pdfBytes) async {
    final raw = await compute(extractPdfTextSync, pdfBytes);
    return _cleanExtractedText(raw);
  }
}
