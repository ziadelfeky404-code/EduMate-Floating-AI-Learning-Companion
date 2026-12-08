import 'dart:convert';
import 'dart:typed_data';

Future<String> prepareOcrImage(Uint8List bytes, String fileName) async {
  final extension = fileName.toLowerCase().split('.').last;
  final mimeType = switch (extension) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'webp' => 'image/webp',
    _ => 'image/png',
  };
  return 'data:$mimeType;base64,${base64Encode(bytes)}';
}

Future<void> removeOcrImage(String path) async {}
