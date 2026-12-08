import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/theme/accessible_theme.dart';
import '../../ai_tutor/services/ai_tutor_client.dart';
import '../../character/controllers/character_controller.dart';
import '../../character/models/character_state.dart';
import '../../character/widgets/mascot_motion_stage.dart';
import '../../perception/models/lesson_content.dart';
import '../../perception/services/content_recognition_service.dart';
import '../../perception/services/content_perception_service.dart';

class CompanionDashboardScreen extends StatefulWidget {
  final bool isArabic;
  final String mascotName;
  final Color mascotColor;
  final String mascotCharacterId;
  final bool captionsEnabled;
  final bool animate;
  final bool screenReadingConsent;
  final int learningLevel;
  final LessonContent currentLesson;
  final MascotAnimationController controller;
  final ValueChanged<LessonContent> onScannedLesson;
  final VoidCallback onExplanation;
  final VoidCallback onHint;
  final ValueChanged<bool> onAnswerEvaluated;
  final VoidCallback onOpenLibrary;
  final String backendBaseUrl;
  final bool offlineDemoMode;

  const CompanionDashboardScreen({
    super.key,
    required this.isArabic,
    required this.mascotName,
    required this.mascotColor,
    this.mascotCharacterId = 'adventurer',
    required this.captionsEnabled,
    required this.animate,
    required this.screenReadingConsent,
    required this.learningLevel,
    required this.currentLesson,
    required this.controller,
    required this.onScannedLesson,
    required this.onExplanation,
    required this.onHint,
    required this.onAnswerEvaluated,
    required this.onOpenLibrary,
    this.backendBaseUrl = '',
    this.offlineDemoMode = false,
  });

  @override
  State<CompanionDashboardScreen> createState() =>
      _CompanionDashboardScreenState();
}

class _CompanionDashboardScreenState extends State<CompanionDashboardScreen> {
  late final AiTutorClient _aiClient;
  final ContentPerceptionService _perceptionService =
      ContentPerceptionService();
  final TextEditingController _answerController = TextEditingController();
  final TextEditingController _questionController = TextEditingController();
  bool _isBusy = false;
  String? _selectedText;

  @override
  void initState() {
    super.initState();
    _aiClient = AiTutorClient(
      backendBaseUrl: widget.backendBaseUrl.isNotEmpty ? widget.backendBaseUrl : null,
    );
  }

  bool get _isArabic => widget.isArabic;
  String get _lessonFocus {
    final selectedBlock = widget.currentLesson.blocks.isNotEmpty
        ? widget.currentLesson.blocks.first.text
        : widget.currentLesson.fullText;
    return (_selectedText ?? selectedBlock).trim();
  }

  @override
  void dispose() {
    _answerController.dispose();
    _questionController.dispose();
    _aiClient.close();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CompanionDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentLesson != widget.currentLesson) {
      _selectedText = null;
    }
  }

  Future<void> _selectContentFile() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final selection = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );
      if (selection == null || selection.files.isEmpty) return;

      final file = selection.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) {
        _showTutorFailure(
          _isArabic
              ? 'تعذّر قراءة الملف المحدد. جرّب ملفاً آخر أو انسخ النص والصقه.'
              : 'Could not read the selected file. Try another one or paste the text.',
        );
        return;
      }

      final extension = (file.extension ?? '').toLowerCase();
      const textExts = {
        'txt', 'md', 'csv', 'json', 'xml', 'html', 'htm', 'rtf', 'log', 'yaml', 'yml',
      };
      const imageExts = {'png', 'jpg', 'jpeg', 'webp', 'bmp', 'gif', 'heic', 'heif'};
      final LessonContent lesson;
      if (extension == 'pdf') {
        lesson = await _perceptionService.extractPdf(
          fileName: file.name,
          bytes: bytes,
        );
      } else if (imageExts.contains(extension)) {
        lesson = await _perceptionService.extractImage(
          fileName: file.name,
          bytes: bytes,
        );
      } else if (textExts.contains(extension)) {
        lesson = await _perceptionService.extractPlainText(
          fileName: file.name,
          bytes: bytes,
        );
      } else {
        // Best-effort: try to read as text for many other formats (e.g. code,
        // subtitles). Complex binaries like DOCX/PPTX need export to PDF/image.
        try {
          lesson = await _perceptionService.extractPlainText(
            fileName: file.name,
            bytes: bytes,
          );
        } on ContentRecognitionException {
          throw ContentRecognitionException(
            _isArabic
                ? 'تعذّر استخراج نص قابل للقراءة من هذا الملف ($extension). الأنواع المدعومة مباشرة: PDF، صور (png/jpg/webp/bmp/gif)، وملفات نصية. لملفات Word/PowerPoint/Excel صدّرها كـ PDF أو صورة واضحة ثم ارفعها.'
                : 'Could not extract readable text from this file ($extension). Directly supported: PDF, images (png/jpg/webp/bmp/gif), and text files. For Word/PowerPoint/Excel, export as PDF or a clear image and upload it.',
          );
        }
      }
      if (!mounted) return;
      widget.onScannedLesson(lesson);
      setState(() => _selectedText = null);
    } on ContentRecognitionException catch (error) {
      if (mounted) _showTutorFailure(error.message);
    } catch (error) {
      if (mounted) {
        _showTutorFailure(
          _isArabic
              ? 'تعذّر استخراج النص: $error'
              : 'Text extraction failed: $error',
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _captureScreenRegion() async {
    if (_isBusy) return;
    if (!_perceptionService.canCaptureScreenRegion) {
      final isAndroid =
          !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
      _showTutorFailure(
        _isArabic
            ? (isAndroid
                ? 'قراءة نص الشاشة غير متاحة حالياً على هذا الجهاز/الإصدار (قد تكون خاصية التعرف على النص غير مدعومة). جرّب رفع صورة واضحة أو ملف PDF/نصي بدلاً من ذلك.'
                : 'قراءة نص الشاشة غير متاحة على هذا الجهاز الآن. جرّب رفع صورة واضحة أو ملف PDF/نصي بدلاً من ذلك.')
            : (isAndroid
                ? 'Screen text reading is not available on this device/build right now (text recognition may be unsupported). Try uploading a clear image, a PDF, or a text file instead.'
                : 'Screen text reading is unavailable on this device right now. Try uploading a clear image, a PDF, or a text file instead.'),
      );
      return;
    }
    if (!widget.screenReadingConsent) {
      _showTutorFailure(
        _isArabic
            ? 'فعّل إذن القراءة عند الطلب من إعدادات الخصوصية أولاً.'
            : 'Enable on-demand screen reading in Privacy settings first.',
      );
      return;
    }
    final isAndroid =
        !kIsWeb && Theme.of(context).platform == TargetPlatform.android;
    final consent = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          _isArabic
              ? (isAndroid ? 'قراءة من الشاشة' : 'التقاط جزء من الشاشة')
              : (isAndroid ? 'Read from screen' : 'Capture a screen region'),
        ),
        content: Text(
          _isArabic
              ? (isAndroid
                  ? 'بعد موافقتك سيظهر طلب نظام أندرويد لمشاركة الشاشة مرة واحدة. عند الموافقة نلتقط لقطة للشاشة الحالية فقط لاستخراج النص التعليمي ثم نُغلق الالتقاط. لا نراقب التطبيقات ولا نسجّل باستمرار.\n\nمهم: بعض التطبيقات (مثل البنوك أو مشغلات الفيديو المحمية) قد تمنع الالتقاط أو تظهر شاشة سوداء. لنتيجة أفضل اجعل النص كبيراً وواضحاً على الشاشة.'
                  : 'بعد موافقتك، سيبدأ EduMate أداة النظام لتحديد منطقة واحدة؛ وقد يطلب النظام إذناً إضافياً. لن نراقب التطبيقات. تُستخدم الصورة مؤقتاً لاستخراج النص ثم تُحذف. قد تمنع بعض التطبيقات الالتقاط.')
              : (isAndroid
                  ? 'After you agree, Android will show a one-time screen sharing prompt. If you approve, we capture a single snapshot of the current screen to extract lesson text and then stop. We do not monitor apps or keep a continuous recording.\n\nImportant: some apps (e.g. banking or protected video players) may block capture or show a black screen. For best results, keep the text large and clear on screen.'
                  : 'After you agree, EduMate will open the system region selector; the operating system may ask for additional permission. We will not monitor apps. The image is used temporarily for OCR and then deleted. Some apps may block capture.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_isArabic ? 'متابعة' : 'Continue'),
          ),
        ],
      ),
    );
    if (consent != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      final lesson = await _perceptionService.captureAndExtractScreenContent(
        userExplicitConsentGranted: true,
      );
      if (!mounted) return;
      widget.onScannedLesson(lesson);
      setState(() => _selectedText = null);
      widget.controller.setState(
        CharacterState.celebrating,
        speechMessage: _isArabic
            ? 'تمام يا بطل! قدرت أقرأ اللي على الشاشة، يلا نشتغل عليه.'
            : 'Great! I read what’s on the screen. Let’s work on it.',
      );
    } on ContentRecognitionException catch (error) {
      if (mounted) _showTutorFailure(error.message);
    } catch (error) {
      if (mounted) {
        _showTutorFailure(
          _isArabic
              ? 'تعذّر التقاط/قراءة الشاشة: $error. جرّب صورة أوضح أو ارفع ملفاً بدلاً من ذلك.'
              : 'Could not capture/read the screen: $error. Try a clearer image or upload a file instead.',
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _clearRecognizedContent() {
    _perceptionService.clearExtractedContent();
    widget.onScannedLesson(
      LessonContent(
        title: _isArabic ? 'لا يوجد محتوى محدد' : 'No content selected',
        fullText: '',
        capturedAt: DateTime.now(),
        isUserPermissionGranted: false,
      ),
    );
    setState(() => _selectedText = null);
  }

  Future<void> _explainLesson() async {
    if (!mounted || _isBusy || widget.currentLesson.fullText.trim().isEmpty) {
      return;
    }
    setState(() => _isBusy = true);
    widget.controller.setState(
      CharacterState.thinking,
      speechMessage: _isArabic
          ? 'ثانية يا بطل، بفكّر في الدرس وبجهّزلك الشرح...'
          : 'Putting the idea together...',
    );
    try {
      final response = await _aiClient.requestExplanation(
        lessonText: widget.currentLesson.fullText,
        selectedText: _selectedText ??
            (widget.currentLesson.blocks.isNotEmpty
                ? widget.currentLesson.blocks.first.text
                : widget.currentLesson.fullText),
        mistakeCount: widget.controller.consecutiveMistakes,
        learningLevel: widget.learningLevel,
      );
      if (!mounted) return;
      widget.controller.setState(
        response.characterAction,
        speechMessage: response.speechTextAr,
      );
      widget.onExplanation();
    } on TutorServiceException catch (error) {
      if (mounted) _showTutorFailure(error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _askAboutLesson() async {
    final question = _questionController.text.trim();
    if (question.isEmpty ||
        _isBusy ||
        widget.currentLesson.fullText.trim().isEmpty) {
      return;
    }

    setState(() => _isBusy = true);
    widget.controller.setState(
      CharacterState.thinking,
      speechMessage: _isArabic
          ? 'تمام، سيبني أفكّر في سؤالك شوية...'
          : 'Thinking about your question...',
    );
    try {
      final response = await _aiClient.requestExplanation(
        lessonText: widget.currentLesson.fullText,
        selectedText: _selectedText,
        childQuestion: question,
        mistakeCount: widget.controller.consecutiveMistakes,
        learningLevel: widget.learningLevel,
      );
      if (!mounted) return;
      widget.controller.setState(
        response.characterAction,
        speechMessage: response.speechTextAr,
      );
    } on TutorServiceException catch (error) {
      if (mounted) _showTutorFailure(error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _requestHint() async {
    if (_isBusy || widget.currentLesson.fullText.trim().isEmpty) return;
    setState(() => _isBusy = true);
    widget.controller.setState(
      CharacterState.thinking,
      speechMessage: _isArabic
          ? 'لحظة، هطلّعلك تلميح يساعدك...'
          : 'Getting a hint for you...',
    );
    try {
      final response = await _aiClient.requestHint(
        lessonText: widget.currentLesson.fullText,
        exercisePrompt: _isArabic
            ? 'ساعدني على فهم هذا الجزء من الدرس: $_lessonFocus'
            : 'Help me understand this part of the lesson: $_lessonFocus',
        mistakeCount: widget.controller.consecutiveMistakes,
        learningLevel: widget.learningLevel,
      );
      if (!mounted) return;
      widget.controller.setState(
        response.characterAction,
        speechMessage: response.speechTextAr,
      );
      widget.onHint();
    } on TutorServiceException catch (error) {
      if (mounted) _showTutorFailure(error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _checkAnswer() async {
    final answer = _answerController.text.trim();
    if (answer.isEmpty ||
        _isBusy ||
        widget.currentLesson.fullText.trim().isEmpty) {
      return;
    }

    setState(() => _isBusy = true);
    widget.controller.setState(
      CharacterState.thinking,
      speechMessage: _isArabic
          ? 'خليني أشوف إجابتك وأفكّر فيها...'
          : 'Checking your answer...',
    );
    try {
      final response = await _aiClient.evaluateAnswer(
        lessonText: widget.currentLesson.fullText,
        exercisePrompt: _isArabic
            ? 'أجب عن هذا الجزء من الدرس: $_lessonFocus'
            : 'Answer about this part of the lesson: $_lessonFocus',
        childAnswer: answer,
        mistakeCount: widget.controller.consecutiveMistakes,
        learningLevel: widget.learningLevel,
      );
      if (!mounted) return;
      if (response.isOutOfScope) {
        widget.controller.speak(response.speechTextAr);
        return;
      }
      final isCorrect = response.characterAction == CharacterState.celebrating;
      if (isCorrect) {
        widget.controller.celebrate();
      } else {
        widget.controller.reportMistake();
        widget.controller.speak(
          response.speechTextAr,
          state: response.characterAction,
        );
      }
      widget.onAnswerEvaluated(isCorrect);
    } on TutorServiceException catch (error) {
      if (mounted) _showTutorFailure(error.message);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showTutorFailure(String message) {
    // Let the mascot say the problem out loud too, so a failed request still
    // gives audible feedback instead of a silent snackbar.
    widget.controller.setState(
      CharacterState.encouraging,
      speechMessage: message,
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final greeting = _isArabic ? 'أهلاً بك، جاهز نتعلّم؟' : 'Ready to learn?';
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 110),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildWelcomeCard(greeting),
              const SizedBox(height: 16),
              _buildPrivacyNotice(),
              const SizedBox(height: 16),
              _buildLessonCard(),
              const SizedBox(height: 16),
              _buildPracticeCard(),
              const SizedBox(height: 16),
              _buildCharacterStates(),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: widget.onOpenLibrary,
                icon: const Icon(Icons.auto_stories_rounded),
                label: Text(
                  _isArabic ? 'استكشف بقية الدروس' : 'Explore more lessons',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(String greeting) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: AccessibleTheme.isHighContrast(context)
              ? const [
                  AppColors.highContrastSurface,
                  AppColors.highContrastBackground,
                ]
              : const [Color(0xFFDDF2FF), Color(0xFFF4FAFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        border: AccessibleTheme.isHighContrast(context)
            ? Border.all(color: AppColors.highContrastAccent, width: 2)
            : null,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 560;
          final mascot = MascotMotionStage(
            controller: widget.controller,
            width: compact ? constraints.maxWidth : 250,
            height: compact ? 290 : 300,
            mascotSize: compact ? 132 : 158,
            mascotColor: widget.mascotColor,
            characterId: widget.mascotCharacterId,
            showCaption: widget.captionsEnabled,
            animate: widget.animate,
          );
          final copy = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AccessibleTheme.isHighContrast(context)
                      ? AppColors.highContrastBackground
                      : Colors.white.withOpacity(0.82),
                  borderRadius: BorderRadius.circular(20),
                  border: AccessibleTheme.isHighContrast(context)
                      ? Border.all(color: AppColors.highContrastAccent)
                      : null,
                ),
                child: Text(
                  _isArabic ? 'رفيقك في التعلّم' : 'Your learning buddy',
                  style: TextStyle(
                    color: AccessibleTheme.isHighContrast(context)
                        ? AppColors.highContrastText
                        : AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                greeting,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                _isArabic
                    ? 'أنا ${widget.mascotName}. نأخذ الدرس خطوة صغيرة في كل مرة.'
                    : 'I’m ${widget.mascotName}. Let’s take one small step at a time.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          );
          return compact
              ? Column(
                  children: [
                    mascot,
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: copy,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: copy),
                    const SizedBox(width: 8),
                    mascot,
                  ],
                );
        },
      ),
    );
  }

  Widget _buildPrivacyNotice() {
    final highContrast = AccessibleTheme.isHighContrast(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AccessibleTheme.positiveSurface(context),
        borderRadius: BorderRadius.circular(18),
        border: highContrast
            ? Border.all(color: AppColors.highContrastAccent, width: 2)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.shield_rounded,
                color: highContrast
                    ? AppColors.highContrastAccent
                    : AppColors.success,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _isArabic
                      ? 'خصوصيتك أولاً: لا يوجد تسجيل مستمر. القراءة تتم بطلبك فقط.'
                      : 'Privacy first: no continuous recording. Reading starts only when you ask.',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Buttons get a full row so the privacy text is never squeezed into
          // single-letter lines on a phone.
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _isBusy ? null : _selectContentFile,
                icon: const Icon(Icons.upload_file_rounded, size: 18),
                label: Text(_isArabic ? 'رفع ملف' : 'Upload file'),
              ),
              Tooltip(
                message: _isArabic
                    ? 'يلتقط لقطة للشاشة الحالية (بعد موافقة النظام) لاستخراج النص. بعض التطبيقات المحمية قد تمنع الالتقاط.'
                    : 'Captures a snapshot of the current screen (after system permission) to extract text. Some protected apps may block capture.',
                child: OutlinedButton.icon(
                  onPressed: _isBusy ? null : _captureScreenRegion,
                  icon: const Icon(Icons.crop_free_rounded, size: 18),
                  label: Text(_isArabic ? 'من الشاشة' : 'From screen'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLessonCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AccessibleTheme.softSurface(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.science_rounded,
                    color: AccessibleTheme.softSurfaceIcon(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.currentLesson.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                ),
                const Icon(Icons.bookmark_border_rounded),
              ],
            ),
            const SizedBox(height: 14),
            if (widget.currentLesson.fullText.isNotEmpty)
              Text(
                widget.currentLesson.fullText,
                style: Theme.of(context).textTheme.bodyLarge,
              )
            else
              Text(
                _isArabic
                    ? 'اختر ملفاً (PDF/صورة/نصي وغيرها) لبدء الشرح. لملفات Word/PowerPoint الأفضل تصديرها كـ PDF أو صورة واضحة.'
                    : 'Pick a file (PDF/image/text and more) to get started. For Word/PowerPoint, exporting as PDF or a clear image works best.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            if (widget.currentLesson.fullText.isNotEmpty)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: _clearRecognizedContent,
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(_isArabic
                      ? 'مسح المحتوى المستخرج'
                      : 'Clear extracted content'),
                ),
              ),
            if (widget.currentLesson.blocks.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.currentLesson.blocks.map((block) {
                  final selected = _selectedText == block.text;
                  final highContrast = AccessibleTheme.isHighContrast(context);
                  return ActionChip(
                    avatar: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 18,
                      color: highContrast
                          ? AppColors.highContrastAccent
                          : AppColors.primary,
                    ),
                    label: Text(block.text),
                    backgroundColor: highContrast
                        ? AppColors.highContrastSurface
                        : (selected ? AppColors.paleBlue : Colors.white),
                    side: highContrast
                        ? const BorderSide(
                            color: AppColors.highContrastAccent,
                            width: 2,
                          )
                        : null,
                    onPressed: () => setState(() {
                      _selectedText = selected ? null : block.text;
                    }),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _questionController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _askAboutLesson(),
              decoration: InputDecoration(
                hintText: _isArabic
                    ? 'اكتب سؤالاً عن نص الدرس'
                    : 'Ask a question about this lesson',
                prefixIcon: const Icon(Icons.question_answer_outlined),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: _isBusy || widget.currentLesson.fullText.isEmpty
                      ? null
                      : _explainLesson,
                  icon: _isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_rounded),
                  label: Text(_isArabic ? 'اشرح لي' : 'Explain this'),
                ),
                OutlinedButton.icon(
                  onPressed: _isBusy || widget.currentLesson.fullText.isEmpty
                      ? null
                      : _requestHint,
                  icon: const Icon(Icons.lightbulb_outline_rounded),
                  label: Text(_isArabic ? 'تلميح' : 'Hint'),
                ),
                OutlinedButton.icon(
                  onPressed: _isBusy || widget.currentLesson.fullText.isEmpty
                      ? null
                      : _askAboutLesson,
                  icon: const Icon(Icons.question_answer_rounded),
                  label: Text(_isArabic ? 'اسأل عن الدرس' : 'Ask about lesson'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPracticeCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.quiz_rounded, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _isArabic ? 'سؤال سريع' : 'Quick question',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                ),
                const Icon(Icons.stars_rounded, color: AppColors.accent),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _isArabic
                  ? 'ما العملية التي تحوّل الماء إلى بخار؟'
                  : 'What process turns water into vapor?',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _answerController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _checkAnswer(),
              decoration: InputDecoration(
                hintText: _isArabic ? 'اكتب إجابتك هنا' : 'Type your answer',
                prefixIcon: const Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _isBusy || widget.currentLesson.fullText.isEmpty
                  ? null
                  : _checkAnswer,
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: Text(_isArabic ? 'تحقّق من إجابتي' : 'Check my answer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterStates() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isArabic
                  ? 'ماذا يفعل ${widget.mascotName} الآن؟'
                  : 'What is ${widget.mascotName} doing now?',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CharacterState.values.map((state) {
                final selected = widget.controller.currentState == state;
                return ChoiceChip(
                  label: Text(
                    _isArabic ? state.displayNameAr : state.displayNameEn,
                  ),
                  selected: selected,
                  onSelected: (value) {
                    if (value) widget.controller.setState(state);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
