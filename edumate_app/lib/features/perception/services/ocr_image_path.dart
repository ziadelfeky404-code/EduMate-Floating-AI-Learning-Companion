import 'dart:typed_data';

import 'ocr_image_path_stub.dart' if (dart.library.io) 'ocr_image_path_io.dart'
    as implementation;

Future<String> prepareOcrImage(Uint8List bytes, String fileName) =>
    implementation.prepareOcrImage(bytes, fileName);

Future<void> removeOcrImage(String path) => implementation.removeOcrImage(path);
