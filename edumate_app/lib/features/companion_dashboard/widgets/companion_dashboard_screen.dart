import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_strings.dart';
import '../../character/controllers/character_controller.dart';
import '../../character/models/character_state.dart';
import '../../character/widgets/animated_companion_canvas.dart';
import '../../perception/models/lesson_content.dart';
import '../../perception/services/content_perception_service.dart';
import '../../ai_tutor/services/ai_tutor_client.dart';

class CompanionDashboardScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final bool isHighContrast;
  final VoidCallback onToggleLanguage;
  final bool isArabic;

  const CompanionDashboardScreen({
    super.key,
    required this.onToggleTheme,
    required this.isHighContrast,
    required this.onToggleLanguage,
    required this.isArabic,
  });

  @override
  State<CompanionDashboardScreen> createState() => _CompanionDashboardScreenState();
}

class _CompanionDashboardScreenState extends State<CompanionDashboardScreen> {
  final CharacterController _charCtrl = CharacterController();
  final ContentPerceptionService _perceptionService = ContentPerceptionService();
  final AiTutorClient _aiClient = AiTutorClient();

  LessonContent _currentLesson = LessonContent.sample();
  bool _isFloatingMode = false;
  Offset _floatingPosition = const Offset(100, 150);
  final TextEditingController _answerCtrl = TextEditingController();

  AppStrings get strings => AppStrings(isArabic: widget.isArabic);

  @override
  void initState() {
    super.initState();
    _charCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _charCtrl.dispose();
    _answerCtrl.dispose();
    super.dispose();
  }

  // Action: User explicitly initiates reading lesson
  Future<void> _handleReadScreen() async {
    _charCtrl.setState(
      CharacterState.thinking,
      speechMessage: widget.isArabic ? 'أفحص النص بعناية... 🔍' : 'Scanning text carefully... 🔍',
    );

    final scanned = await _perceptionService.captureAndExtractScreenContent(
      userExplicitConsentGranted: true,
    );

    if (scanned != null) {
      setState(() {
        _currentLesson = scanned;
      });
      _charCtrl.speak(
        widget.isArabic
            ? 'وجدت درساً رائعاً عن "${scanned.title}"! هل تحب أن أشرحه لك؟ 📖'
            : 'Found a great lesson: "${scanned.title}"! Shall I explain it? 📖',
        state: CharacterState.talking,
      );
    }
  }

  // Action: Explain lesson
  Future<void> _handleExplainLesson() async {
    _charCtrl.setState(CharacterState.thinking);
    final response = await _aiClient.requestExplanation(
      lessonText: _currentLesson.fullText,
      selectedText: _currentLesson.blocks.isNotEmpty ? _currentLesson.blocks.first.text : null,
      mistakeCount: _charCtrl.consecutiveMistakes,
    );
    _charCtrl.setState(
      response.characterAction,
      speechMessage: response.speechTextAr,
    );
  }

  // Action: Request scaffolding hint
  Future<void> _handleRequestHint() async {
    final response = await _aiClient.requestHint(
      lessonText: _currentLesson.fullText,
      exercisePrompt: 'كيف تتكون السحب؟',
      mistakeCount: _charCtrl.consecutiveMistakes,
    );
    _charCtrl.provideHint(response.speechTextAr);
  }

  // Action: Evaluate answer
  Future<void> _handleCheckAnswer() async {
    final answer = _answerCtrl.text.trim();
    if (answer.isEmpty) return;

    final response = await _aiClient.evaluateAnswer(
      lessonText: _currentLesson.fullText,
      exercisePrompt: 'كيف تتكون السحب؟',
      childAnswer: answer,
      mistakeCount: _charCtrl.consecutiveMistakes,
    );

    if (response.characterAction == CharacterState.celebrating) {
      _charCtrl.celebrate();
    } else {
      _charCtrl.reportMistake();
      _charCtrl.speak(response.speechTextAr, state: response.characterAction);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.appName),
        backgroundColor: widget.isHighContrast ? AppColors.highContrastSurface : AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          // Language Switcher
          TextButton.icon(
            onPressed: widget.onToggleLanguage,
            icon: const Icon(Icons.language, color: Colors.white),
            label: Text(
              strings.languageSwitch,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          // High Contrast Toggle
          IconButton(
            tooltip: strings.highContrast,
            onPressed: widget.onToggleTheme,
            icon: Icon(
              widget.isHighContrast ? Icons.brightness_7 : Icons.contrast,
              color: Colors.white,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Main Educational Content & Controls Area
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Privacy Banner
                _buildPrivacyNotice(),

                const SizedBox(height: 16),

                // Character Presentation Card (Inside EduMate)
                if (!_isFloatingMode) _buildCompanionHeroSection(),

                const SizedBox(height: 20),

                // Character States Behavior Test Strip
                _buildCharacterStateBar(),

                const SizedBox(height: 20),

                // Lesson Content Card
                _buildLessonCard(),

                const SizedBox(height: 20),

                // Student Interactive Practice Section
                _buildPracticeSection(),

                const SizedBox(height: 30),

                // Floating Overlay Simulation Switch
                _buildFloatingToggleCard(),
              ],
            ),
          ),

          // Draggable Floating Overlay Simulation
          if (_isFloatingMode)
            Positioned(
              left: _floatingPosition.dx,
              top: _floatingPosition.dy,
              child: GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    _floatingPosition += details.delta;
                  });
                },
                child: Material(
                  elevation: 12,
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.primary, width: 2.5),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.drag_indicator, size: 20, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              strings.characterName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(width: 12),
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () => setState(() => _isFloatingMode = false),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                        AnimatedCompanionCanvas(
                          size: 130,
                          state: _charCtrl.currentState,
                          speechText: _charCtrl.currentSpeech,
                          pointingTarget: _charCtrl.pointingTarget,
                          onTap: () {
                            _charCtrl.speak(
                              widget.isArabic ? 'أنا هنا معك! اسألني عن أي نقطة 🌟' : 'I am here with you! Ask me anytime 🌟',
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPrivacyNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.success.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.security, color: AppColors.success),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              strings.privacyBanner,
              style: const TextStyle(
                color: Color(0xFF1B5E20),
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompanionHeroSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          children: [
            AnimatedCompanionCanvas(
              size: 180,
              state: _charCtrl.currentState,
              speechText: _charCtrl.currentSpeech,
              pointingTarget: _charCtrl.pointingTarget,
              onTap: () {
                _charCtrl.celebrate();
              },
            ),
            const SizedBox(height: 12),
            Text(
              strings.characterName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            Text(
              strings.companionMotto,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterStateBar() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.animation, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  widget.isArabic ? 'محاكي سلوك الشخصية (9 حالات):' : 'Character Behaviors Simulator (9 States):',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CharacterState.values.map((s) {
                final isSelected = _charCtrl.currentState == s;
                return ChoiceChip(
                  label: Text(
                    widget.isArabic ? s.displayNameAr : s.displayNameEn,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? Colors.white : Colors.black87,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  onSelected: (val) {
                    if (val) {
                      _charCtrl.setState(s);
                    }
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLessonCard() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.menu_book, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _currentLesson.title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: strings.readScreen,
                  icon: const Icon(Icons.document_scanner, color: AppColors.primary),
                  onPressed: _handleReadScreen,
                ),
              ],
            ),
            const Divider(height: 20),
            Text(
              _currentLesson.fullText,
              style: const TextStyle(fontSize: 16, height: 1.7),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                ElevatedButton.icon(
                  onPressed: _handleExplainLesson,
                  icon: const Icon(Icons.lightbulb_outline),
                  label: Text(strings.explainText),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _handleRequestHint,
                  icon: const Icon(Icons.help_outline),
                  label: Text(strings.giveHint),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: const Color(0xFF3E2723),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPracticeSection() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.quiz, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  widget.isArabic ? 'تمرين سريع للتأكد من الفهم:' : 'Quick Practice Question:',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              widget.isArabic
                  ? 'سؤال: ما هي العملية التي يتحول فيها الماء إلى بخار يصعد للسماء؟'
                  : 'Question: What is the process where water turns into vapor and rises?',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _answerCtrl,
              decoration: InputDecoration(
                hintText: widget.isArabic ? 'اكتب إجابتك هنا (مثلاً: التبخر)...' : 'Type your answer here...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _handleCheckAnswer,
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(widget.isArabic ? 'تحقق من إجابتي ⭐' : 'Check My Answer ⭐'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingToggleCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE7F6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF673AB7).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.layers, color: Color(0xFF673AB7), size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isArabic ? 'تجربة الرفيق العائم (Floating Companion)' : 'Test Floating Companion Mode',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  widget.isArabic
                      ? 'يمكنك سحب الشخصية وتحريكها فوق التطبيقات وطلب المساعدة في أي وقت.'
                      : 'Drag character anywhere above windows and get help anytime.',
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                ),
              ],
            ),
          ),
          Switch(
            value: _isFloatingMode,
            activeColor: const Color(0xFF673AB7),
            onChanged: (val) {
              setState(() {
                _isFloatingMode = val;
              });
              if (val) {
                _charCtrl.speak(
                  widget.isArabic ? 'أنا الآن أطفو معك! اسحبني لأي مكان تريد 🚀' : 'I am floating with you! Drag me anywhere 🚀',
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
