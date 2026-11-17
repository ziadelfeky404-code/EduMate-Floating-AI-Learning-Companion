import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme/accessible_theme.dart';
import 'features/companion_dashboard/widgets/companion_dashboard_screen.dart';

class EduMateApp extends StatefulWidget {
  const EduMateApp({super.key});

  @override
  State<EduMateApp> createState() => _EduMateAppState();
}

class _EduMateAppState extends State<EduMateApp> {
  bool _isHighContrast = false;
  bool _isArabic = true;

  void _toggleTheme() {
    setState(() {
      _isHighContrast = !_isHighContrast;
    });
  }

  void _toggleLanguage() {
    setState(() {
      _isArabic = !_isArabic;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EduMate - رفيق التعلّم الذكي',
      debugShowCheckedModeBanner: false,
      theme: AccessibleTheme.lightTheme(isHighContrast: _isHighContrast),
      locale: _isArabic ? const Locale('ar') : const Locale('en'),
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
        textDirection: _isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: CompanionDashboardScreen(
          isHighContrast: _isHighContrast,
          onToggleTheme: _toggleTheme,
          isArabic: _isArabic,
          onToggleLanguage: _toggleLanguage,
        ),
      ),
    );
  }
}
