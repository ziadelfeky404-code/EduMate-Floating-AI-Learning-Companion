import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'core/theme/accessible_theme.dart';
import 'core/models/edu_mate_preferences.dart';
import 'core/services/speech_service.dart';
import 'features/onboarding/widgets/onboarding_flow_screen.dart';
import 'features/character/controllers/character_controller.dart';
import 'features/character/models/character_state.dart';
import 'features/perception/models/lesson_content.dart';
import 'features/companion_dashboard/widgets/companion_dashboard_screen.dart';
import 'features/companion_dashboard/widgets/application_pages.dart';
import 'features/companion_dashboard/widgets/floating_companion_overlay.dart';
import 'features/companion_dashboard/services/overlay_platform_service.dart';

class EduMateApp extends StatefulWidget {
  const EduMateApp({super.key});

  @override
  State<EduMateApp> createState() => _EduMateAppState();
}

class _EduMateAppState extends State<EduMateApp> with WidgetsBindingObserver {
  EduMatePreferences _preferences = const EduMatePreferences();
  final MascotAnimationController _characterController =
      MascotAnimationController();
  final OverlayPlatformService _overlayService = OverlayPlatformService();
  final SpeechService _speech = SpeechService();
  String? _lastSpokenText;
  final List<LessonContent> _lessons = [LessonContent.sample()];
  int _selectedLessonIndex = 0;
  int _selectedPage = 0;
  bool _hasCompletedOnboarding = false;
  bool _nativeOverlayEnabled = false;
  int _explanationCount = 0;
  int _hintCount = 0;
  int _answerCount = 0;
  int _correctAnswerCount = 0;
  int _goalMinutes = 20;
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _speech.setEnabled(_preferences.speechEnabled);
    _speech.onSpeechStart = _onSpeechStart;
    _speech.onSpeechComplete = _onSpeechComplete;
    _characterController.addListener(_syncOverlayCharacter);
    _characterController.addListener(_speakCharacter);
    _overlayService.setVisibilityListener((visible) {
      if (mounted && visible != _nativeOverlayEnabled) {
        setState(() => _nativeOverlayEnabled = visible);
      }
    });
    _overlayService.setQuickHelpListener(_handleOverlayQuickHelp);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _characterController.removeListener(_syncOverlayCharacter);
    _characterController.removeListener(_speakCharacter);
    _speech.stop();
    _overlayService.setVisibilityListener(null);
    _overlayService.setQuickHelpListener(null);
    _characterController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _hasCompletedOnboarding) {
      _refreshOverlayState();
    }
  }

  Future<void> _refreshOverlayState() async {
    if (!_overlayService.supportsSystemOverlay) return;
    final visible = await _overlayService.isVisible();
    if (mounted && visible != _nativeOverlayEnabled) {
      setState(() => _nativeOverlayEnabled = visible);
    }
  }

  void _syncOverlayCharacter() {
    if (!_nativeOverlayEnabled) return;
    _overlayService.updateCharacter(
      mascotName: _preferences.mascotName,
      mascotColor: _preferences.mascotColor.toARGB32(),
      captionsEnabled: _preferences.captionsEnabled,
      isArabic: _preferences.isArabic,
      animate: !_preferences.reducedMotion,
      state: _characterController.currentState.animationName,
      speech: _characterController.currentSpeech,
      characterId: _preferences.mascotCharacterId,
      opacity: _preferences.overlayOpacity,
    );
  }

  /// Called whenever the mascot changes state or line. The guard prevents a
  /// rebuild or a movement tick from repeating the same sentence.
  void _speakCharacter() {
    final text = _characterController.currentSpeech;
    if (text == _lastSpokenText) return;
    _lastSpokenText = text;
    _speech.speak(text);
  }

  /// عندما يبدأ النطق الفعلي، تحويل الشخصية إلى حالة "يتكلم" بحيث يتحرك فمها
  /// وجسدها مع الكلام (مزامنة مع ملف Lottie `talking`).
  void _onSpeechStart() {
    if (!mounted) return;
    final current = _characterController.currentState;
    // لا نقطع حالات الاحتفال أو التشجيع لأن النطق بدأ؛ نتركها حتى تنتهي.
    if (current == CharacterState.celebrating ||
        current == CharacterState.encouraging) {
      return;
    }
    _characterController.setState(CharacterState.talking);
  }

  /// عندما ينتهي النطق، إعادة الشخصية إلى السكون ما لم تكن في حالة مقصودة.
  void _onSpeechComplete() {
    if (!mounted) return;
    final current = _characterController.currentState;
    if (current == CharacterState.talking) {
      _characterController.resetToIdle();
    }
  }

  void _updatePreferences(EduMatePreferences preferences) {
    setState(() => _preferences = preferences);
    _speech.setEnabled(preferences.speechEnabled);
    _syncOverlayCharacter();
  }

  void _toggleLanguage() {
    _updatePreferences(
      _preferences.copyWith(isArabic: !_preferences.isArabic),
    );
  }

  Future<void> _toggleNativeOverlay() async {
    try {
      if (_nativeOverlayEnabled) {
        await _overlayService.stop();
        if (mounted) {
          setState(() {
            _nativeOverlayEnabled = false;
            _preferences = _preferences.copyWith(floatingEnabled: false);
          });
        }
        return;
      }

      final permitted = await _overlayService.requestPermission();
      if (!permitted) {
        _showOverlayMessage(
          _preferences.isArabic
              ? 'لم يُمنح إذن الظهور فوق التطبيقات؛ يمكنك تفعيله ثم المحاولة مجدداً.'
              : 'Overlay permission was not granted. Enable it and try again.',
        );
        return;
      }
      final started = await _overlayService.start(
        mascotName: _preferences.mascotName,
        mascotColor: _preferences.mascotColor.toARGB32(),
        captionsEnabled: _preferences.captionsEnabled,
        isArabic: _preferences.isArabic,
        animate: !_preferences.reducedMotion,
        state: _characterController.currentState.animationName,
        speech: _characterController.currentSpeech,
        characterId: _preferences.mascotCharacterId,
        opacity: _preferences.overlayOpacity,
      );
      if (!started) {
        _showOverlayMessage(
          _preferences.isArabic
              ? 'تعذّر إنشاء النافذة العائمة للرفيق.'
              : 'The floating buddy window could not be created.',
        );
      }
      if (mounted) {
        setState(() {
          _nativeOverlayEnabled = started;
          _preferences = _preferences.copyWith(floatingEnabled: started);
        });
      }
    } on PlatformException catch (error) {
      _showOverlayMessage(
        error.message ??
            (_preferences.isArabic
                ? 'حدث خطأ أثناء تشغيل الشخصية العائمة.'
                : 'The floating companion could not be started.'),
      );
    }
  }

  void _showOverlayMessage(String message) {
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openLibrary() {
    setState(() => _selectedPage = 1);
  }

  void _handleOverlayQuickHelp() {
    if (!mounted) return;
    setState(() => _selectedPage = 0);
    final isArabic = _preferences.isArabic;
    final hasLesson =
        _lessons[_selectedLessonIndex].fullText.trim().isNotEmpty;
    final msg = isArabic
        ? (hasLesson
            ? 'أنا معاك يا بطل! دوس «اشرح لي» أو اكتب سؤالك عن الدرس وأنا هساعدك.'
            : 'أنا معاك! ارفع ملف PDF أو صورة، أو اختار درس من المكتبة ويلا نبدأ.')
        : (hasLesson
            ? 'I’m here to help! Tap "Explain this" or ask a question about the lesson.'
            : 'I’m here! Upload a PDF/image or pick a lesson from the library so I can help.');
    final state = _characterController.currentState == CharacterState.sleeping
        ? CharacterState.idle
        : CharacterState.encouraging;
    _characterController.setState(state, speechMessage: msg);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = _preferences.isArabic;
    final baseTheme = AccessibleTheme.lightTheme(
      isHighContrast: _preferences.highContrast,
    );
    return MaterialApp(
      scaffoldMessengerKey: _messengerKey,
      title: 'EduMate - رفيق التعلّم الذكي',
      debugShowCheckedModeBanner: false,
      theme: baseTheme,
      // A single text scaler at the top of the tree scales *all* text,
      // including hard-coded TextStyles and the mascot speech bubble.
      // textTheme.apply(fontSizeFactor:) only touched theme styles and left
      // the rest at their original size, which looked like the setting did
      // nothing (and could throw when the slider value was off a division).
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(_preferences.fontScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      locale: isArabic ? const Locale('ar') : const Locale('en'),
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: _hasCompletedOnboarding
            ? _buildApplication(context)
            : OnboardingFlowScreen(
                preferences: _preferences,
                onComplete: (preferences) {
                  setState(() {
                    _preferences = preferences;
                    _hasCompletedOnboarding = true;
                  });
                  _speech.setEnabled(preferences.speechEnabled);
                  _lastSpokenText = _characterController.currentSpeech;
                  _speech.speak(_characterController.currentSpeech);
                },
              ),
      ),
    );
  }

  Widget _buildApplication(BuildContext context) {
    final isArabic = _preferences.isArabic;
    final currentLesson = _lessons[_selectedLessonIndex];

    final pages = <Widget>[
      CompanionDashboardScreen(
        isArabic: isArabic,
        mascotName: _preferences.mascotName,
        mascotColor: _preferences.mascotColor,
        mascotCharacterId: _preferences.mascotCharacterId,
        captionsEnabled: _preferences.captionsEnabled,
        animate: !_preferences.reducedMotion,
        screenReadingConsent: _preferences.screenReadingConsent,
        learningLevel: _preferences.learningLevel,
        currentLesson: currentLesson,
        controller: _characterController,
        onScannedLesson: (lesson) {
          setState(() {
            if (lesson.fullText.isEmpty) {
              _lessons[_selectedLessonIndex] = lesson;
            } else {
              _lessons.add(lesson);
              _selectedLessonIndex = _lessons.length - 1;
            }
          });
        },
        onExplanation: () => setState(() => _explanationCount++),
        onHint: () => setState(() => _hintCount++),
        onAnswerEvaluated: (correct) {
          setState(() {
            _answerCount++;
            if (correct) _correctAnswerCount++;
          });
        },
        onOpenLibrary: _openLibrary,
        backendBaseUrl: _preferences.backendBaseUrl,
        offlineDemoMode: _preferences.offlineDemoMode,
      ),
      LessonLibraryScreen(
        isArabic: isArabic,
        lessons: _lessons,
        selectedIndex: _selectedLessonIndex,
        onSelectLesson: (index) {
          setState(() {
            _selectedLessonIndex = index;
            _selectedPage = 0;
          });
        },
        onAddSampleLesson: () {
          setState(() {
            _lessons.add(LessonContent.sample());
            _selectedLessonIndex = _lessons.length - 1;
          });
        },
      ),
      AssistantSettingsScreen(
        preferences: _preferences,
        onPreferencesChanged: _updatePreferences,
        onRequestNativeOverlay: _toggleNativeOverlay,
        supportsNativeOverlay: _overlayService.supportsSystemOverlay,
        isAndroid: _overlayService.isAndroid,
        nativeOverlayEnabled: _nativeOverlayEnabled,
      ),
      AccessibilitySettingsScreen(
        preferences: _preferences,
        onPreferencesChanged: _updatePreferences,
      ),
      FamilyDashboardScreen(
        isArabic: isArabic,
        explanations: _explanationCount,
        hints: _hintCount,
        answers: _answerCount,
        correctAnswers: _correctAnswerCount,
        goalMinutes: _goalMinutes,
        onGoalChanged: (value) => setState(() => _goalMinutes = value),
        updatesEnabled: _preferences.parentUpdatesEnabled,
        onUpdatesChanged: (value) => _updatePreferences(
          _preferences.copyWith(parentUpdatesEnabled: value),
        ),
        sessionMinutes: 12,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: Color(0xFFE2F3FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Color(0xFF1687D9),
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              isArabic ? 'إيدوميت' : 'EduMate',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isArabic ? 'تبديل اللغة' : 'Switch language',
            onPressed: _toggleLanguage,
            icon: const Icon(Icons.language_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedPage,
            children: pages,
          ),
          if (_preferences.floatingEnabled && !_nativeOverlayEnabled)
            Positioned.fill(
              child: FloatingCompanionOverlay(
                controller: _characterController,
                mascotName: _preferences.mascotName,
                mascotColor: _preferences.mascotColor,
                characterId: _preferences.mascotCharacterId,
                isArabic: isArabic,
                captionsEnabled: _preferences.captionsEnabled,
                animate: !_preferences.reducedMotion,
                opacity: _preferences.overlayOpacity,
                onQuickHelp: _handleOverlayQuickHelp,
              ),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedPage,
        onDestinationSelected: (index) {
          setState(() => _selectedPage = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: isArabic ? 'الرئيسية' : 'Home',
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book_rounded),
            label: isArabic ? 'المكتبة' : 'Library',
          ),
          NavigationDestination(
            icon: const Icon(Icons.smart_toy_outlined),
            selectedIcon: const Icon(Icons.smart_toy_rounded),
            label: isArabic ? 'المساعد' : 'Assistant',
          ),
          NavigationDestination(
            icon: const Icon(Icons.accessibility_new_outlined),
            selectedIcon: const Icon(Icons.accessibility_new_rounded),
            label: isArabic ? 'الإتاحة' : 'Accessibility',
          ),
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups_rounded),
            label: isArabic ? 'الأسرة' : 'Family',
          ),
        ],
      ),
    );
  }
}
