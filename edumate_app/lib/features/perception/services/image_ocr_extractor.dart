import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';

import 'content_recognition_service.dart';
import 'ocr_image_path.dart';

class TesseractImageTextRecognizer implements ImageTextRecognizer {
  @override
  bool get isAvailable =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<String> recognize(
    Uint8List imageBytes, {
    required String language,
    required String fileName,
  }) async {
    final path = await prepareOcrImage(imageBytes, fileName);
    try {
      return await TesseractOcr.extractText(
        path,
        config: OCRConfig(
          language: language,
          engine: OCREngine.tesseract,
          options: const {'preserve_interword_spaces': '1'},
        ),
      );
    } on MissingPluginException {
      throw const ContentRecognitionException(
        'Image OCR is not installed on this device. You can use a PDF with selectable text instead.',
      );
    } on PlatformException catch (error) {
      throw ContentRecognitionException(
        error.message ??
            'Could not read text from the image. Try a clearer image or a PDF with selectable text.',
      );
    } finally {
      await removeOcrImage(path);
    }
  }
}
