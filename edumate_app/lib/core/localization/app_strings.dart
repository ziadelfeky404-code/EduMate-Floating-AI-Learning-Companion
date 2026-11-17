class AppStrings {
  final bool isArabic;
  const AppStrings({this.isArabic = true});

  // App General
  String get appName => isArabic ? 'إيدوميت: الرفيق التعليمي العائم' : 'EduMate: Floating AI Learning Companion';
  String get characterName => isArabic ? 'مشمش (المساعد الذكي)' : 'Mishmish (Smart Buddy)';
  String get companionMotto => isArabic ? 'أنا معك في كل خطوة يا بطل! 🌟' : 'With you at every step, champ! 🌟';

  // Character States
  String get stateIdle => isArabic ? 'استرخاء (Idle)' : 'Idle';
  String get stateWalking => isArabic ? 'يمشي (Walking)' : 'Walking';
  String get stateRunning => isArabic ? 'يجري (Running)' : 'Running';
  String get statePointing => isArabic ? 'يشير للمحتوى (Pointing)' : 'Pointing';
  String get stateTalking => isArabic ? 'يتحدث ويشرح (Talking)' : 'Talking';
  String get stateThinking => isArabic ? 'يفكر (Thinking)' : 'Thinking';
  String get stateCelebrating => isArabic ? 'يحتفل بالنجاح! (Celebrating)' : 'Celebrating!';
  String get stateEncouraging => isArabic ? 'يشجع بعد الخطأ (Encouraging)' : 'Encouraging';
  String get stateHinting => isArabic ? 'يقدم تلميحاً (Hinting)' : 'Giving Hints';

  // Actions & Floating Toolbar
  String get readScreen => isArabic ? 'اقرأ محتوى الشاشة 📸' : 'Read Screen 📸';
  String get explainText => isArabic ? 'اشرح هذا لي 💡' : 'Explain This 💡';
  String get giveHint => isArabic ? 'أعطني تلميحاً ذكياً 🔍' : 'Give Me a Hint 🔍';
  String get celebrateMe => isArabic ? 'أجبت بشكل صحيح! 🎉' : 'I Got It Right! 🎉';
  String get struggleMe => isArabic ? 'أجد صعوبة في الحل 💭' : 'I Need Help 💭';

  // Privacy & Safety
  String get privacyBanner => isArabic
      ? '🔒 خصوصيتك محمية: لا يتم تسجيل الشاشة باستمرار. القراءة تتم فقط عند طلبك.'
      : '🔒 Privacy Protected: Screen is never continuously recorded. Scanning occurs strictly on demand.';

  // Accessibility
  String get highContrast => isArabic ? 'نمط التباين العالي' : 'High Contrast Mode';
  String get dyslexiaFont => isArabic ? 'خط مريح للقراءة' : 'Dyslexia-Friendly Font';
  String get voiceSpeech => isArabic ? 'القراءة الصوتية التلقائية' : 'Auto Voice TTS';
  String get languageSwitch => isArabic ? 'English' : 'عربي';
}
