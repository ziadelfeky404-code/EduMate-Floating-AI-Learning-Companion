import 'package:flutter/material.dart';

class EduMatePreferences {
  final bool isArabic;
  final bool highContrast;
  final bool captionsEnabled;
  final bool speechEnabled;
  final bool reducedMotion;
  final bool assistantEnabled;
  final bool screenReadingConsent;
  final bool floatingEnabled;
  final bool parentUpdatesEnabled;
  final double fontScale;
  /// 0.35 = very transparent, 1.0 = fully opaque. Applies to floating buddy.
  final double overlayOpacity;
  final int learningLevel;
  final String mascotName;
  final String tutorStyle;
  final Color mascotColor;
  /// Selectable buddy character (sprite presets: adventurer, hero, lina, guard).
  final String mascotCharacterId;

  /// Backend API base URL (e.g., http://192.168.1.7:3001/api/v1). Empty = use platform default.
  final String backendBaseUrl;

  /// When true, use local grounded fallback only (no network calls). Perfect for demos.
  final bool offlineDemoMode;

  const EduMatePreferences({
    this.isArabic = true,
    this.highContrast = false,
    this.captionsEnabled = true,
    this.speechEnabled = true,
    this.reducedMotion = false,
    this.assistantEnabled = true,
    this.screenReadingConsent = false,
    this.floatingEnabled = true,
    this.parentUpdatesEnabled = true,
    this.fontScale = 1,
    this.overlayOpacity = 0.88,
    this.learningLevel = 2,
    this.mascotName = 'مغامر',
    this.tutorStyle = 'stepByStep',
    this.mascotColor = const Color(0xFF42A5F5),
    this.mascotCharacterId = 'adventurer',
    this.backendBaseUrl = '',
    this.offlineDemoMode = false,
  });

  EduMatePreferences copyWith({
    bool? isArabic,
    bool? highContrast,
    bool? captionsEnabled,
    bool? speechEnabled,
    bool? reducedMotion,
    bool? assistantEnabled,
    bool? screenReadingConsent,
    bool? floatingEnabled,
    bool? parentUpdatesEnabled,
    double? fontScale,
    double? overlayOpacity,
    int? learningLevel,
    String? mascotName,
    String? tutorStyle,
    Color? mascotColor,
    String? mascotCharacterId,
  }) {
    return EduMatePreferences(
      isArabic: isArabic ?? this.isArabic,
      highContrast: highContrast ?? this.highContrast,
      captionsEnabled: captionsEnabled ?? this.captionsEnabled,
      speechEnabled: speechEnabled ?? this.speechEnabled,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      assistantEnabled: assistantEnabled ?? this.assistantEnabled,
      screenReadingConsent:
          screenReadingConsent ?? this.screenReadingConsent,
      floatingEnabled: floatingEnabled ?? this.floatingEnabled,
      parentUpdatesEnabled:
          parentUpdatesEnabled ?? this.parentUpdatesEnabled,
      fontScale: fontScale ?? this.fontScale,
      overlayOpacity: overlayOpacity ?? this.overlayOpacity,
      learningLevel: learningLevel ?? this.learningLevel,
      mascotName: mascotName ?? this.mascotName,
      tutorStyle: tutorStyle ?? this.tutorStyle,
      mascotColor: mascotColor ?? this.mascotColor,
      mascotCharacterId: mascotCharacterId ?? this.mascotCharacterId,
      backendBaseUrl: backendBaseUrl ?? this.backendBaseUrl,
      offlineDemoMode: offlineDemoMode ?? this.offlineDemoMode,
    );
  }
}
