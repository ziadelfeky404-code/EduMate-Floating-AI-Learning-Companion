import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:screen_capturer/screen_capturer.dart';

import 'content_recognition_service.dart';

const MethodChannel _screenCaptureChannel =
    MethodChannel('com.edumate.app/screen_capture');

ScreenRegionCaptureProvider? createScreenRegionCaptureProvider() {
  if (Platform.isAndroid) {
    return AndroidScreenRegionCaptureProvider();
  }
  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    return DesktopScreenRegionCaptureProvider();
  }
  return null;
}

/// Android captures the current screen through MediaProjection after the user
/// explicitly grants the system permission. Region cropping is not exposed by
/// the OS in one step, so the full screen is captured and OCR'd; the child can
/// still pick the relevant lesson from a clear image/PDF when needed.
class AndroidScreenRegionCaptureProvider
    implements ScreenRegionCaptureProvider {
  @override
  Future<Uint8List> captureSelectedRegion() async {
    try {
      final bytes =
          await _screenCaptureChannel.invokeMethod<Uint8List>('captureScreen');
      if (bytes == null || bytes.isEmpty) {
        throw const ContentRecognitionException(
          'لم يتم التقاط الشاشة. ربما أُلغِي الإذن أو منع النظام الالتقاط.',
        );
      }
      return bytes;
    } on PlatformException catch (error) {
      final code = error.code;
      if (code == 'CANCELLED') {
        throw const ContentRecognitionException(
          'تم إلغاء قراءة الشاشة. اضغط "من الشاشة" ثم وافق على طلب مشاركة الشاشة من النظام ليتم التقاط لقطة واحدة.',
        );
      }
      if (code == 'PERMISSION_DENIED') {
        throw const ContentRecognitionException(
          'لم يُمنح إذن قراءة الشاشة. اضغط "من الشاشة" ووافق على طلب النظام (مشاركة/تسجيل الشاشة) ثم جرّب مرة أخرى.',
        );
      }
      if (code == 'CAPTURE_STOPPED') {
        throw const ContentRecognitionException(
          'أوقف النظام قراءة الشاشة قبل اكتمالها. أبقِ التطبيق مفتوحاً ووافق على طلب مشاركة الشاشة، وتأكد أن الصفحة ظاهرة بالكامل. إذا تكرر ذلك على جهازك، جرّب أخذ لقطة شاشة ثم رفعها كصورة.',
        );
      }
      if (code == 'TIMEOUT') {
        throw const ContentRecognitionException(
          'استغرق التقاط الشاشة وقتاً طويلاً ولم يكتمل. افتح الصفحة التي تريد قراءتها بوضوح ثم جرّب مرة أخرى، أو ارفع صورة/PDF.',
        );
      }
      if (code == 'BUSY') {
        throw const ContentRecognitionException(
          'هناك محاولة قراءة شاشة جارية بالفعل. انتظر لحظة ثم جرّب مرة أخرى.',
        );
      }
      if (code == 'UNSUPPORTED') {
        throw ContentRecognitionException(
          error.message ??
              'قراءة الشاشة غير مدعومة على هذا الجهاز. جرّب رفع صورة أو ملف PDF بدلاً من ذلك.',
        );
      }
      throw ContentRecognitionException(
        error.message ??
            'تعذّر التقاط الشاشة على هذا الجهاز (قد يمنع التطبيق الحالي أو النظام الالتقاط). جرّب أخذ لقطة شاشة ورفعها كصورة، أو ارفع PDF.',
      );
    }
  }
}

class DesktopScreenRegionCaptureProvider
    implements ScreenRegionCaptureProvider {
  @override
  Future<Uint8List> captureSelectedRegion() async {
    final capturer = ScreenCapturer.instance;
    if (Platform.isMacOS && !await capturer.isAccessAllowed()) {
      await capturer.requestAccess();
      if (!await capturer.isAccessAllowed()) {
        throw const ContentRecognitionException(
          'Screen capture permission was not granted in macOS settings.',
        );
      }
    }

    final temporaryDirectory =
        await Directory.systemTemp.createTemp('edumate_region_');
    final imagePath =
        '${temporaryDirectory.path}${Platform.pathSeparator}region.png';
    try {
      final result = await capturer.capture(
        mode: CaptureMode.region,
        imagePath: imagePath,
        copyToClipboard: false,
        silent: false,
      );
      final bytes = result?.imageBytes;
      if (bytes == null || bytes.isEmpty) {
        throw const ContentRecognitionException(
          'No screen region was captured. The selection may have been '
          'cancelled or blocked by the application.',
        );
      }
      return bytes;
    } on PlatformException catch (error) {
      throw ContentRecognitionException(
        error.message ??
            'The operating system or application blocked screen capture.',
      );
    } finally {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    }
  }
}
