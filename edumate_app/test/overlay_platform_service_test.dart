import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:edumate_app/features/companion_dashboard/services/overlay_platform_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.edumate.app/overlay');

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('Windows overlay actions share the native method channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final service = OverlayPlatformService();
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'requestOverlayPermission':
        case 'startOverlay':
        case 'isOverlayVisible':
          return true;
        default:
          return null;
      }
    });

    expect(service.supportsSystemOverlay, isTrue);
    expect(await service.requestPermission(), isTrue);
    expect(
      await service.start(
        mascotName: 'Mishmish',
        mascotColor: 0xFF1687D9,
        captionsEnabled: true,
        isArabic: false,
        animate: true,
        state: 'idle',
        speech: 'Ready to learn!',
      ),
      isTrue,
    );
    expect(await service.isVisible(), isTrue);
    await service.setPosition(const Offset(20, 40));
    await service.stop();

    expect(calls.map((call) => call.method), [
      'requestOverlayPermission',
      'startOverlay',
      'isOverlayVisible',
      'setOverlayPosition',
      'stopOverlay',
    ]);
    expect(calls[1].arguments, containsPair('mascotName', 'Mishmish'));
    expect(calls[3].arguments, containsPair('x', 20));
    expect(calls[3].arguments, containsPair('y', 40));
  });

  test('unsupported platforms do not claim a system overlay', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final service = OverlayPlatformService();

    expect(service.supportsSystemOverlay, isFalse);
    expect(await service.requestPermission(), isFalse);
    expect(
        await service.start(
          mascotName: 'Mishmish',
          mascotColor: 0xFF1687D9,
          captionsEnabled: true,
          isArabic: true,
          animate: true,
          state: 'idle',
          speech: '',
        ),
        isFalse);
  });
}
