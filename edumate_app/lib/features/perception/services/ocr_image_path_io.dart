import 'dart:io';
import 'dart:typed_data';

Future<String> prepareOcrImage(Uint8List bytes, String fileName) async {
  final directory = await Directory.systemTemp.createTemp('edumate_ocr_');
  final extension =
      RegExp(r'\.[a-zA-Z0-9]{1,6}$').firstMatch(fileName)?.group(0) ?? '.png';
  final imageFile = File(
    '${directory.path}${Platform.pathSeparator}image$extension',
  );
  try {
    await imageFile.writeAsBytes(bytes, flush: true);
    return imageFile.path;
  } catch (_) {
    await directory.delete(recursive: true);
    rethrow;
  }
}

Future<void> removeOcrImage(String path) async {
  final imageFile = File(path);
  if (await imageFile.exists()) {
    await imageFile.delete();
  }
  final parent = imageFile.parent;
  if (await parent.exists()) {
    await parent.delete();
  }
}
