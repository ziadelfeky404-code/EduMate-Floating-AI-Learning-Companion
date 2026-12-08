import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class OverlayPlatformService {
  static const MethodChannel _channel =
      MethodChannel('com.edumate.app/overlay');

  bool get supportsSystemOverlay =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.windows);

  bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  ValueChanged<bool>? _visibilityListener;
  VoidCallback? _quickHelpListener;

  void setVisibilityListener(ValueChanged<bool>? listener) {
    _visibilityListener = listener;
    _ensureHandler();
  }

  void setQuickHelpListener(VoidCallback? listener) {
    _quickHelpListener = listener;
    _ensureHandler();
  }

  void _ensureHandler() {
    if (!supportsSystemOverlay) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'overlayVisibilityChanged' && call.arguments is bool) {
        _visibilityListener?.call(call.arguments as bool);
      } else if (call.method == 'overlayQuickHelp') {
        _quickHelpListener?.call();
      }
    });
  }

  Future<bool> hasPermission() async {
    if (!supportsSystemOverlay) return false;
    return await _channel.invokeMethod<bool>('hasOverlayPermission') ?? false;
  }

  Future<bool> requestPermission() async {
    if (!supportsSystemOverlay) return false;
    return await _channel.invokeMethod<bool>('requestOverlayPermission') ??
        false;
  }

  Future<bool> start({
    required String mascotName,
    required int mascotColor,
    required bool captionsEnabled,
    required bool isArabic,
    required bool animate,
    required String state,
    required String speech,
    String characterId = 'adventurer',
    double opacity = 0.88,
  }) async {
    if (!supportsSystemOverlay) return false;
    return await _channel.invokeMethod<bool>('startOverlay', {
          'mascotName': mascotName,
          'mascotColor': mascotColor,
          'characterId': characterId,
          'captionsEnabled': captionsEnabled,
          'isArabic': isArabic,
          'animate': animate,
          'state': state,
          'speech': speech,
          'opacity': opacity,
        }) ??
        false;
  }

  Future<void> stop() async {
    if (!supportsSystemOverlay) return;
    await _channel.invokeMethod<void>('stopOverlay');
  }

  Future<bool> isVisible() async {
    if (!supportsSystemOverlay) return false;
    return await _channel.invokeMethod<bool>('isOverlayVisible') ?? false;
  }

  Future<void> updateCharacter({
    required String mascotName,
    required int mascotColor,
    required bool captionsEnabled,
    required bool isArabic,
    required bool animate,
    required String state,
    required String speech,
    String characterId = 'adventurer',
    double opacity = 0.88,
  }) async {
    if (!supportsSystemOverlay) return;
    await _channel.invokeMethod<void>('updateCharacter', {
      'mascotName': mascotName,
      'mascotColor': mascotColor,
      'characterId': characterId,
      'captionsEnabled': captionsEnabled,
      'isArabic': isArabic,
      'animate': animate,
      'state': state,
      'speech': speech,
      'opacity': opacity,
    });
  }

  Future<void> setPosition(Offset position) async {
    if (!supportsSystemOverlay) return;
    await _channel.invokeMethod<void>('setOverlayPosition', {
      'x': position.dx.round(),
      'y': position.dy.round(),
    });
  }
}
