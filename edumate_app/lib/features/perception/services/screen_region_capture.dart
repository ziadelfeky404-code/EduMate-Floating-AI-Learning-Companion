import 'content_recognition_service.dart';
import 'screen_region_capture_stub.dart'
    if (dart.library.io) 'screen_region_capture_io.dart' as implementation;

ScreenRegionCaptureProvider? createScreenRegionCaptureProvider() =>
    implementation.createScreenRegionCaptureProvider();
