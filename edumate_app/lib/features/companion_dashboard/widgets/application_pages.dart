import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/edu_mate_preferences.dart';
import '../../../core/theme/accessible_theme.dart';
import '../../perception/models/lesson_content.dart';

const double _kMinFontScale = 0.9;
const double _kMaxFontScale = 1.4;
const int _kFontScaleDivisions = 5;

/// Flutter's Slider asserts that [value] sits exactly on a division step.
/// Floating point arithmetic (e.g. 1.0 - 0.9 = 0.09999999999999998) makes a
/// plain 1.0 default fail that assertion, which is why the text-size slider
/// threw an error instead of resizing text. Snap every value to a whole step.
double _snappedFontScale(double value) {
  const step = (_kMaxFontScale - _kMinFontScale) / _kFontScaleDivisions;
  final clamped = value.clamp(_kMinFontScale, _kMaxFontScale).toDouble();
  final steps = ((clamped - _kMinFontScale) / step).round();
  return double.parse(
    (_kMinFontScale + steps * step).clamp(_kMinFontScale, _kMaxFontScale)
        .toStringAsFixed(2),
  );
}

class LessonLibraryScreen extends StatelessWidget {
  final bool isArabic;
  final List<LessonContent> lessons;
  final int selectedIndex;
  final ValueChanged<int> onSelectLesson;
  final VoidCallback onAddSampleLesson;

  const LessonLibraryScreen({
    super.key,
    required this.isArabic,
    required this.lessons,
    required this.selectedIndex,
    required this.onSelectLesson,
    required this.onAddSampleLesson,
  });

  @override
  Widget build(BuildContext context) {
    return _PageScaffold(
      title: isArabic ? 'مكتبتي' : 'My library',
      subtitle: isArabic
          ? 'دروس قصيرة وسهلة الرجوع إليها.'
          : 'Your lessons, ready whenever you need them.',
      icon: Icons.menu_book_rounded,
      action: FilledButton.icon(
        onPressed: onAddSampleLesson,
        icon: const Icon(Icons.add_rounded),
        label: Text(isArabic ? 'درس تجريبي' : 'Sample lesson'),
      ),
      child: Column(
        children: [
          _LibrarySummary(
            count: lessons.length,
            isArabic: isArabic,
          ),
          const SizedBox(height: 14),
          for (var index = 0; index < lessons.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _LessonCard(
                lesson: lessons[index],
                isArabic: isArabic,
                selected: index == selectedIndex,
                onTap: () => onSelectLesson(index),
              ),
            ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AccessibleTheme.softSurface(context),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    color: AccessibleTheme.softSurfaceIcon(context)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isArabic
                        ? 'لقراءة PDF أو صورة، استخدم زر «رفع ملف» في الصفحة الرئيسية.'
                        : 'To read a PDF or image, use the “Upload file” button on the home page.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AssistantSettingsScreen extends StatelessWidget {
  final EduMatePreferences preferences;
  final ValueChanged<EduMatePreferences> onPreferencesChanged;
  final VoidCallback onRequestNativeOverlay;
  final bool supportsNativeOverlay;
  final bool isAndroid;
  final bool nativeOverlayEnabled;

  const AssistantSettingsScreen({
    super.key,
    required this.preferences,
    required this.onPreferencesChanged,
    required this.onRequestNativeOverlay,
    required this.supportsNativeOverlay,
    required this.isAndroid,
    required this.nativeOverlayEnabled,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = preferences.isArabic;
    return _PageScaffold(
      title: isArabic ? 'إعدادات المساعد' : 'Assistant settings',
      subtitle: isArabic
          ? 'اضبط طريقة الشرح ومكان ظهور مشمش.'
          : 'Tune how your buddy explains and where it appears.',
      icon: Icons.tune_rounded,
      child: Column(
        children: [
          _SettingsGroup(
            title: isArabic ? 'طريقة التعلّم' : 'Learning style',
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.auto_awesome_rounded),
                title: Text(isArabic ? 'تفعيل المساعد' : 'Enable assistant'),
                subtitle: Text(
                  isArabic
                      ? 'شرح وتلميحات مرتبطة بالدرس المحدد.'
                      : 'Get explanations and hints grounded in the selected lesson.',
                ),
                value: preferences.assistantEnabled,
                onChanged: (value) => onPreferencesChanged(
                  preferences.copyWith(assistantEnabled: value),
                ),
              ),
              const Divider(height: 1, indent: 64),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isArabic ? 'إيقاع الشرح' : 'Explanation pace',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'stepByStep',
                          icon: const Icon(Icons.format_list_numbered_rounded),
                          label: Text(isArabic ? 'خطوة بخطوة' : 'Step by step'),
                        ),
                        ButtonSegment(
                          value: 'concise',
                          icon: const Icon(Icons.bolt_rounded),
                          label: Text(isArabic ? 'مختصر' : 'Brief'),
                        ),
                      ],
                      selected: {preferences.tutorStyle},
                      onSelectionChanged: (selection) => onPreferencesChanged(
                        preferences.copyWith(tutorStyle: selection.first),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, indent: 64),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 16),
                child: DropdownButtonFormField<int>(
                  initialValue: preferences.learningLevel,
                  decoration: InputDecoration(
                    labelText:
                        isArabic ? 'مستوى سهولة الشرح' : 'Explanation level',
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 0,
                      child: Text(isArabic ? 'مبسّط جداً' : 'Very simple'),
                    ),
                    DropdownMenuItem(
                      value: 1,
                      child: Text(isArabic ? 'مبسّط' : 'Simple'),
                    ),
                    DropdownMenuItem(
                      value: 2,
                      child: Text(isArabic ? 'متوازن' : 'Balanced'),
                    ),
                    DropdownMenuItem(
                      value: 3,
                      child: Text(isArabic ? 'تفصيل أكثر' : 'More detail'),
                    ),
                    DropdownMenuItem(
                      value: 4,
                      child: Text(isArabic ? 'تفصيلي' : 'Detailed'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      onPreferencesChanged(
                        preferences.copyWith(learningLevel: value),
                      );
                    }
                  },
                ),
              ),
              const Divider(height: 1, indent: 64),
              SwitchListTile(
                secondary: const Icon(Icons.verified_user_outlined),
                title: Text(isArabic
                    ? 'الالتزام بنص الدرس'
                    : 'Ground answers in lessons'),
                subtitle: Text(
                  isArabic
                      ? 'مفعّل دائماً لتقليل الإجابات غير المرتبطة بالمحتوى.'
                      : 'Always on to keep answers connected to lesson content.',
                ),
                value: true,
                onChanged: null,
              ),
              const Divider(height: 1, indent: 64),
              ListTile(
                leading: const Icon(Icons.link_rounded),
                title: Text(isArabic ? 'رابط السيرفر (Backend URL)' : 'Backend server URL'),
                subtitle: Text(
                  preferences.backendBaseUrl.isEmpty
                      ? (isArabic
                          ? 'افتراضي: يكتشف المنصة تلقائياً (محاكي/ويب/جهاز).'
                          : 'Default: auto-detect platform (emulator/web/device).')
                      : preferences.backendBaseUrl,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                trailing: const Icon(Icons.edit_rounded, size: 20),
                onTap: () => _showBackendUrlDialog(context, isArabic, preferences, onPreferencesChanged),
              ),
              const Divider(height: 1, indent: 64),
              SwitchListTile(
                secondary: const Icon(Icons.wifi_off_rounded),
                title: Text(isArabic ? 'وضع العرض التوضيحي (أوفلاين)' : 'Offline demo mode'),
                subtitle: Text(
                  isArabic
                      ? 'يشرح من نص الدرس فقط، من غير نت. مناسب للعروض في الكلية.'
                      : 'Explains from lesson text only, no internet. Good for college demos.',
                ),
                value: preferences.offlineDemoMode,
                onChanged: (value) => onPreferencesChanged(
                  preferences.copyWith(offlineDemoMode: value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsGroup(
            title: isArabic ? 'الرفيق العائم' : 'Floating buddy',
            children: [
              ListTile(
                leading: const Icon(Icons.layers_rounded),
                title: Text(
                  isArabic
                      ? 'نافذة فوق التطبيقات الأخرى'
                      : 'Overlay above other apps',
                ),
                subtitle: Text(
                  nativeOverlayEnabled
                      ? (isArabic
                          ? 'مفعّل — اضغط على الرفيق لفتح EduMate.'
                          : 'Enabled — tap your buddy to open EduMate.')
                      : isAndroid
                          ? (isArabic
                              ? 'اختياري على Android ويتطلب إذن الظهور فوق التطبيقات.'
                              : 'Optional on Android; requires overlay permission.')
                          : supportsNativeOverlay
                              ? (isArabic
                                  ? 'نافذة Windows شفافة وعائمة فوق التطبيقات.'
                                  : 'A transparent Windows window floating above other apps.')
                              : (isArabic
                                  ? 'النافذة العائمة على مستوى النظام غير متاحة على هذا الجهاز.'
                                  : 'System-wide floating windows are unavailable on this device.'),
                ),
                trailing: supportsNativeOverlay
                    ? FilledButton(
                        onPressed: onRequestNativeOverlay,
                        child: Text(
                          nativeOverlayEnabled
                              ? (isArabic ? 'إيقاف' : 'Turn off')
                              : (isArabic ? 'تفعيل' : 'Enable'),
                        ),
                      )
                    : const Icon(Icons.desktop_windows_rounded),
              ),
              const Divider(height: 1, indent: 64),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.opacity_rounded),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isArabic ? 'شفافية الرفيق' : 'Buddy transparency',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        Text('${(preferences.overlayOpacity * 100).round()}%'),
                      ],
                    ),
                    Slider(
                      value: preferences.overlayOpacity.clamp(0.35, 1.0),
                      min: 0.35,
                      max: 1.0,
                      divisions: 13,
                      label: '${(preferences.overlayOpacity * 100).round()}%',
                      onChanged: (value) => onPreferencesChanged(
                        preferences.copyWith(overlayOpacity: value),
                      ),
                    ),
                    Text(
                      isArabic
                          ? 'خلّي الرفيق شفاف شوية فوق الشاشة، ويبان أوضح وقت الكلام.'
                          : 'Keep the buddy slightly transparent on screen; it becomes clearer while speaking.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsGroup(
            title: isArabic ? 'الخصوصية' : 'Privacy',
            children: [
              ListTile(
                leading: const Icon(Icons.lock_outline_rounded),
                title: Text(isArabic ? 'قراءة الشاشة' : 'Screen reading'),
                subtitle: Text(
                  preferences.screenReadingConsent
                      ? (isArabic
                          ? 'مسموح عند طلبك فقط؛ لا يوجد تسجيل مستمر.'
                          : 'Allowed only when requested; no continuous recording.')
                      : (isArabic
                          ? 'غير مفعّلة. يمكنك منح موافقة صريحة من إعدادات الإتاحة.'
                          : 'Off. Grant explicit consent in accessibility settings.'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsGroup(
            title: isArabic ? 'حول التطبيق والمصادر' : 'About & credits',
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: Text(isArabic ? 'شخصيات الرفيق' : 'Buddy characters'),
                subtitle: Text(
                  isArabic
                      ? 'رسومات الشخصيات (Sprites) من Kenney (kenney.nl) — حزم شخصيات ألعاب منصات — مرخّصة برخصة CC0 1.0 (ملكية عامة). تم ذكر المصدر تقديراً للمؤلف.'
                      : 'Character sprites from Kenney (kenney.nl) — platformer/character art packs — licensed CC0 1.0 (public domain). Credited with thanks to the creator.',
                ),
              ),
              const Divider(height: 1, indent: 64),
              ListTile(
                leading: const Icon(Icons.gavel_rounded),
                title: Text(isArabic ? 'حقوق وملكية' : 'Rights & licensing'),
                subtitle: Text(
                  isArabic
                      ? 'لا ندرج شخصيات كرتونية مشهورة أو مواد محمية بحقوق نشر/علامات تجارية دون إذن أو ترخيص إعادة توزيع مؤكد. يمكنك إضافة شخصيات مرخّصة بشكل صحيح داخل التطبيق مع ذكر المصدر عند اللزوم.'
                      : 'We do not include famous copyrighted cartoon characters or other protected materials without confirmed permission/redistribution rights. You may add properly licensed characters in-app and include credits where required.',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AccessibilitySettingsScreen extends StatelessWidget {
  final EduMatePreferences preferences;
  final ValueChanged<EduMatePreferences> onPreferencesChanged;

  const AccessibilitySettingsScreen({
    super.key,
    required this.preferences,
    required this.onPreferencesChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = preferences.isArabic;
    return _PageScaffold(
      title: isArabic ? 'الإتاحة والراحة' : 'Accessibility',
      subtitle: isArabic
          ? 'اجعل القراءة والتفاعل مناسبين لك.'
          : 'Adjust reading and interaction to feel comfortable.',
      icon: Icons.accessibility_new_rounded,
      child: Column(
        children: [
          _SettingsGroup(
            title: isArabic ? 'العرض والقراءة' : 'Display and reading',
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.contrast_rounded),
                title: Text(isArabic ? 'تباين عالٍ' : 'High contrast'),
                subtitle: Text(
                  isArabic
                      ? 'ألوان أوضح للقراءة والرؤية.'
                      : 'Stronger colors for clearer reading.',
                ),
                value: preferences.highContrast,
                onChanged: (value) => onPreferencesChanged(
                  preferences.copyWith(highContrast: value),
                ),
              ),
              const Divider(height: 1, indent: 64),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.text_fields_rounded),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            isArabic ? 'حجم النص' : 'Text size',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Text('${(preferences.fontScale * 100).round()}%'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton(
                            tooltip: isArabic ? 'تصغير النص' : 'Smaller text',
                            icon: const Icon(Icons.zoom_out_rounded),
                            onPressed: preferences.fontScale <= _kMinFontScale
                                ? null
                                : () => onPreferencesChanged(
                                    preferences.copyWith(
                                      fontScale: _snappedFontScale(
                                        preferences.fontScale - 0.1,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            min: _kMinFontScale,
                            max: _kMaxFontScale,
                            divisions: _kFontScaleDivisions,
                            value: _snappedFontScale(preferences.fontScale),
                            label:
                                '${(preferences.fontScale * 100).round()}%',
                            onChanged: (value) => onPreferencesChanged(
                              preferences.copyWith(
                                fontScale: _snappedFontScale(value),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton(
                            tooltip: isArabic ? 'تكبير النص' : 'Larger text',
                            icon: const Icon(Icons.zoom_in_rounded),
                            onPressed: preferences.fontScale >= _kMaxFontScale
                                ? null
                                : () => onPreferencesChanged(
                                    preferences.copyWith(
                                      fontScale: _snappedFontScale(
                                        preferences.fontScale + 0.1,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      isArabic
                          ? 'معاينة: النص الأكبر يجعل القراءة أهدأ.'
                          : 'Preview: larger text can make reading easier.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsGroup(
            title: isArabic ? 'الحركة والصوت' : 'Motion and speech',
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.closed_caption_rounded),
                title:
                    Text(isArabic ? 'إظهار الترجمة النصية' : 'Show captions'),
                subtitle: Text(
                  isArabic
                      ? 'تظهر كلمات الرفيق داخل فقاعة الكلام.'
                      : 'Show your buddy’s words in a speech bubble.',
                ),
                value: preferences.captionsEnabled,
                onChanged: (value) => onPreferencesChanged(
                  preferences.copyWith(captionsEnabled: value),
                ),
              ),
              const Divider(height: 1, indent: 64),
              SwitchListTile(
                secondary: const Icon(Icons.record_voice_over_rounded),
                title: Text(isArabic ? 'نطق كلام الرفيق' : 'Speak mascot lines'),
                subtitle: Text(
                  isArabic
                      ? 'يقرأ الرفيق إجابته بصوت الجهاز عند توفر صوت مناسب.'
                      : 'Your buddy reads answers aloud when a suitable device voice is available.',
                ),
                value: preferences.speechEnabled,
                onChanged: (value) => onPreferencesChanged(
                  preferences.copyWith(speechEnabled: value),
                ),
              ),
              const Divider(height: 1, indent: 64),
              SwitchListTile(
                secondary: const Icon(Icons.motion_photos_off_rounded),
                title: Text(isArabic ? 'تقليل الحركة' : 'Reduce motion'),
                subtitle: Text(
                  isArabic
                      ? 'إيقاف الحركة المتكررة للشخصية.'
                      : 'Pause the mascot’s repeating animation.',
                ),
                value: preferences.reducedMotion,
                onChanged: (value) => onPreferencesChanged(
                  preferences.copyWith(reducedMotion: value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsGroup(
            title: isArabic ? 'إذن القراءة' : 'Reading permission',
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.document_scanner_outlined),
                title: Text(
                  isArabic
                      ? 'السماح بالقراءة عند الطلب'
                      : 'Allow reading on request',
                ),
                subtitle: Text(
                  isArabic
                      ? 'لا يعمل الالتقاط في الخلفية، ويمكنك إيقاف الإذن هنا.'
                      : 'Capture never runs in the background; revoke consent here.',
                ),
                value: preferences.screenReadingConsent,
                onChanged: (value) => onPreferencesChanged(
                  preferences.copyWith(screenReadingConsent: value),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FamilyDashboardScreen extends StatelessWidget {
  final bool isArabic;
  final int explanations;
  final int hints;
  final int answers;
  final int correctAnswers;
  final int goalMinutes;
  final ValueChanged<int> onGoalChanged;
  final bool updatesEnabled;
  final ValueChanged<bool> onUpdatesChanged;
  final int sessionMinutes;

  const FamilyDashboardScreen({
    super.key,
    required this.isArabic,
    required this.explanations,
    required this.hints,
    required this.answers,
    required this.correctAnswers,
    required this.goalMinutes,
    required this.onGoalChanged,
    required this.updatesEnabled,
    required this.onUpdatesChanged,
    required this.sessionMinutes,
  });

  @override
  Widget build(BuildContext context) {
    final accuracy =
        answers == 0 ? 0 : (correctAnswers * 100 / answers).round();
    return _PageScaffold(
      title: isArabic ? 'لوحة الأسرة' : 'Family dashboard',
      subtitle: isArabic
          ? 'متابعة هادئة للتقدم، من دون ضغط أو مقارنة.'
          : 'A calm view of progress, without pressure or comparison.',
      icon: Icons.groups_rounded,
      child: Column(
        children: [
          GridView.count(
            crossAxisCount: MediaQuery.sizeOf(context).width > 650 ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              _MetricCard(
                icon: Icons.menu_book_rounded,
                value: '$explanations',
                label: isArabic ? 'شروح' : 'Explanations',
                color: AppColors.primary,
              ),
              _MetricCard(
                icon: Icons.lightbulb_outline_rounded,
                value: '$hints',
                label: isArabic ? 'تلميحات' : 'Hints',
                color: AppColors.warning,
              ),
              _MetricCard(
                icon: Icons.check_circle_outline_rounded,
                value: '$correctAnswers / $answers',
                label: isArabic ? 'إجابات صحيحة' : 'Correct answers',
                color: AppColors.success,
              ),
              _MetricCard(
                icon: Icons.timer_outlined,
                value: '$sessionMinutes',
                label: isArabic ? 'دقائق في الجلسة' : 'Minutes this session',
                color: const Color(0xFF7E57C2),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsGroup(
            title: isArabic ? 'هدف اليوم' : 'Daily goal',
            children: [
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isArabic
                          ? 'هدف قصير يساعد على الاستمرار.'
                          : 'A small goal helps build a steady habit.',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      min: 10,
                      max: 60,
                      divisions: 5,
                      value: goalMinutes.toDouble(),
                      label: '$goalMinutes ${isArabic ? 'دقيقة' : 'min'}',
                      onChanged: (value) => onGoalChanged(value.round()),
                    ),
                    Text(
                      '$goalMinutes ${isArabic ? 'دقيقة يومياً' : 'minutes per day'}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: Text(isArabic
                    ? 'تذكير الأسرة بالتقدم'
                    : 'Family progress reminders'),
                value: updatesEnabled,
                onChanged: onUpdatesChanged,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.paleBlue,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(
              isArabic
                  ? 'التقدم الحالي: $accuracy٪ من الإجابات صحيحة. كل محاولة خطوة للأمام.'
                  : 'Current accuracy: $accuracy%. Every attempt is progress.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _PageScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? action;
  final Widget child;

  const _PageScaffold({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 108),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AccessibleTheme.softSurface(context),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      icon,
                      color: AccessibleTheme.softSurfaceIcon(context),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 4),
                        Text(subtitle,
                            style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  if (action != null) ...[
                    const SizedBox(width: 8),
                    action!,
                  ],
                ],
              ),
              const SizedBox(height: 20),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsGroup({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 18, 6),
            child: Text(
              title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _LibrarySummary extends StatelessWidget {
  final int count;
  final bool isArabic;

  const _LibrarySummary({required this.count, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    final iconColor = AccessibleTheme.softSurfaceIcon(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AccessibleTheme.softSurface(context),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(Icons.auto_stories_rounded, color: iconColor, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isArabic ? '$count دروس محفوظة' : '$count saved lessons',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Icon(Icons.search_rounded, color: iconColor),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  final LessonContent lesson;
  final bool isArabic;
  final bool selected;
  final VoidCallback onTap;

  const _LessonCard({
    required this.lesson,
    required this.isArabic,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final excerpt = lesson.fullText.length > 100
        ? '${lesson.fullText.substring(0, 100)}…'
        : lesson.fullText;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : AccessibleTheme.softSurface(context),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  Icons.science_rounded,
                  color: selected
                      ? Theme.of(context).colorScheme.onPrimary
                      : AccessibleTheme.softSurfaceIcon(context),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      excerpt,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                color: AccessibleTheme.isHighContrast(context)
                    ? AppColors.highContrastAccent
                    : (selected ? AppColors.success : AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showBackendUrlDialog(
  BuildContext context,
  bool isArabic,
  EduMatePreferences preferences,
  ValueChanged<EduMatePreferences> onPreferencesChanged,
) async {
  final controller = TextEditingController(text: preferences.backendBaseUrl);
  final formKey = GlobalKey<FormState>();
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(isArabic ? 'رابط السيرفر' : 'Backend server URL'),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: isArabic ? 'مثال: http://192.168.1.7:3001/api/v1' : 'e.g., http://192.168.1.7:3001/api/v1',
            hintText: isArabic ? 'اتركه فارغاً للاكتشاف التلقائي' : 'Leave empty for auto-detect',
            border: const OutlineInputBorder(),
          ),
          validator: (value) {
            if (value != null && value.trim().isNotEmpty) {
              final uri = Uri.tryParse(value.trim());
              if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
                return isArabic ? 'رابط غير صالح' : 'Invalid URL';
              }
            }
            return null;
          },
          autofocus: true,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(isArabic ? 'إلغاء' : 'Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (formKey.currentState!.validate()) {
              Navigator.pop(ctx, controller.text.trim());
            }
          },
          child: Text(isArabic ? 'حفظ' : 'Save'),
        ),
      ],
    ),
  );
  if (result != null && context.mounted) {
    onPreferencesChanged(preferences.copyWith(backendBaseUrl: result));
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _MetricCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color),
            Text(
              value,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
