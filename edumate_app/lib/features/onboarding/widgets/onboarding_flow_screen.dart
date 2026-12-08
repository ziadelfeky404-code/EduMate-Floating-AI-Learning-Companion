import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/models/edu_mate_preferences.dart';
import '../../../core/theme/accessible_theme.dart';
import '../../character/models/character_state.dart';
import '../../character/models/mascot_character.dart';
import '../../character/widgets/animated_companion_canvas.dart';

class OnboardingFlowScreen extends StatefulWidget {
  final EduMatePreferences preferences;
  final ValueChanged<EduMatePreferences> onComplete;

  const OnboardingFlowScreen({
    super.key,
    required this.preferences,
    required this.onComplete,
  });

  @override
  State<OnboardingFlowScreen> createState() => _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends State<OnboardingFlowScreen> {
  late final TextEditingController _nameController;
  late Color _mascotColor;
  late String _mascotCharacterId;
  late bool _isArabic;
  bool _screenReadingConsent = false;
  bool _floatingEnabled = true;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.preferences.mascotName);
    _mascotColor = widget.preferences.mascotColor;
    _mascotCharacterId = widget.preferences.mascotCharacterId;
    _isArabic = widget.preferences.isArabic;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _continue() {
    if (_step < 2) {
      setState(() => _step++);
      return;
    }

    final name = _nameController.text.trim();
    final preset = MascotCharacter.fromId(_mascotCharacterId);
    widget.onComplete(
      widget.preferences.copyWith(
        mascotName:
            name.isEmpty ? preset.nameFor(_isArabic) : name,
        mascotColor: _mascotColor,
        mascotCharacterId: _mascotCharacterId,
        screenReadingConsent: _screenReadingConsent,
        floatingEnabled: _floatingEnabled,
        isArabic: _isArabic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = _isArabic
        ? ['رفيق صغير، تعلّم كبير', 'إعداد الخصوصية والأذونات', 'صمّم رفيقك']
        : [
            'A little buddy for big learning',
            'Privacy and permissions',
            'Make your buddy yours'
          ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AccessibleTheme.softSurface(context),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          color: AccessibleTheme.softSurfaceIcon(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'EduMate',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _isArabic = !_isArabic),
                        child: Text(
                          _isArabic ? 'English' : 'عربي',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: List.generate(
                      3,
                      (index) => Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 6,
                          margin: EdgeInsetsDirectional.only(
                            end: index == 2 ? 0 : 8,
                          ),
                          decoration: BoxDecoration(
                            color: index <= _step
                                ? AppColors.primary
                                : AppColors.primary.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      _isArabic
                          ? 'الخطوة ${_step + 1} من 3'
                          : 'Step ${_step + 1} of 3',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: SingleChildScrollView(
                        key: ValueKey(_step),
                        child: _buildStep(titles[_step]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (_step > 0)
                        OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: Text(_isArabic ? 'رجوع' : 'Back'),
                        ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: _continue,
                        icon: Icon(
                          _step == 2
                              ? Icons.rocket_launch_rounded
                              : Icons.arrow_forward_rounded,
                        ),
                        label: Text(
                          _step == 2
                              ? (_isArabic ? 'ابدأ التعلّم' : 'Start learning')
                              : (_isArabic ? 'متابعة' : 'Continue'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep(String title) {
    switch (_step) {
      case 0:
        return _buildWelcome(title);
      case 1:
        return _buildPermissions(title);
      default:
        return _buildCustomization(title);
    }
  }

  Widget _buildWelcome(String title) {
    return Column(
      children: [
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: AccessibleTheme.isHighContrast(context)
                  ? const [
                      AppColors.highContrastSurface,
                      AppColors.highContrastBackground,
                    ]
                  : const [Color(0xFFE2F3FF), Color(0xFFF4F9FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(32),
            border: AccessibleTheme.isHighContrast(context)
                ? Border.all(color: AppColors.highContrastAccent, width: 2)
                : null,
          ),
          child: Column(
            children: [
              AnimatedCompanionCanvas(
                state: CharacterState.celebrating,
                speechText: _isArabic
                    ? 'أهلاً! أنا هنا لأتعلّم معك 🌟'
                    : 'Hi! Let’s learn together 🌟',
                size: 190,
                mascotColor: _mascotColor,
                characterId: _mascotCharacterId,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                _isArabic
                    ? 'مشمش يشرح الدروس خطوة بخطوة، ويشجّعك على المحاولة بطريقتك.'
                    : 'Mishmish explains lessons step by step and cheers you on.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _FeaturePill(
                icon: Icons.menu_book_rounded,
                text: _isArabic
                    ? 'دروسك في مكان واحد'
                    : 'Your lessons in one place',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _FeaturePill(
                icon: Icons.favorite_rounded,
                text:
                    _isArabic ? 'تشجيع بلا ضغط' : 'Kind, pressure-free support',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPermissions(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          _isArabic
              ? 'أنت تختار ما تسمح به. لا تتم قراءة الشاشة إلا بعد طلبك.'
              : 'You choose what to allow. The screen is only read when you ask.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        _PermissionTile(
          icon: Icons.document_scanner_rounded,
          title: _isArabic ? 'قراءة درس عند طلبي' : 'Read a lesson when I ask',
          description: _isArabic
              ? 'موافقة لهذه التجربة فقط؛ لا يوجد تسجيل مستمر.'
              : 'One-time consent for this demo; no continuous recording.',
          value: _screenReadingConsent,
          onChanged: (value) => setState(() => _screenReadingConsent = value),
        ),
        const SizedBox(height: 12),
        _PermissionTile(
          icon: Icons.bubble_chart_rounded,
          title: _isArabic
              ? 'إظهار الرفيق داخل التطبيق'
              : 'Show the buddy in the app',
          description: _isArabic
              ? 'يمكنك سحبه وإخفاؤه في أي وقت.'
              : 'Drag or minimize the buddy whenever you like.',
          value: _floatingEnabled,
          onChanged: (value) => setState(() => _floatingEnabled = value),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AccessibleTheme.positiveSurface(context),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(
                Icons.shield_outlined,
                color: AccessibleTheme.isHighContrast(context)
                    ? AppColors.highContrastAccent
                    : AppColors.success,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _isArabic
                      ? 'لا نبدأ التسجيل أو الالتقاط في الخلفية.'
                      : 'No background recording or capture is started.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCustomization(String title) {
    const colors = [
      Color(0xFF42A5F5),
      Color(0xFF26A69A),
      Color(0xFF7E57C2),
      Color(0xFFEF8A44),
      Color(0xFFE76F92),
      Color(0xFFFFD54F),
    ];

    final currentPreset = MascotCharacter.fromId(_mascotCharacterId);
    final displayName = _nameController.text.isEmpty
        ? currentPreset.nameFor(_isArabic)
        : _nameController.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          _isArabic
              ? 'اختر شخصية كأنها من لعبة، وجرّبها مع الحركة والتفاعل.'
              : 'Pick a game-like buddy character and see it come alive.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AccessibleTheme.softSurface(context),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            children: [
              AnimatedCompanionCanvas(
                state: CharacterState.celebrating,
                speechText: _isArabic
                    ? 'مرحباً! أنا $displayName 👋'
                    : 'Hi! I’m $displayName 👋',
                size: 160,
                mascotColor: _mascotColor,
                characterId: _mascotCharacterId,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nameController,
                maxLength: 18,
                decoration: InputDecoration(
                  labelText: _isArabic ? 'اسم الرفيق' : 'Buddy name',
                  prefixIcon: const Icon(Icons.edit_rounded),
                  counterText: '',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          _isArabic ? 'اختر الشخصية' : 'Choose a character',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: MascotCharacter.presets.map((preset) {
            final selected = preset.id == _mascotCharacterId;
            return Semantics(
              button: true,
              selected: selected,
              label: preset.nameFor(_isArabic),
              child: InkWell(
                onTap: () => setState(() {
                  _mascotCharacterId = preset.id;
                  _mascotColor = preset.defaultColor;
                  if (_nameController.text.trim().isEmpty ||
                      MascotCharacter.presets.any((p) =>
                          p.nameAr == _nameController.text.trim() ||
                          p.nameEn == _nameController.text.trim())) {
                    _nameController.text = preset.nameFor(_isArabic);
                    _nameController.selection = TextSelection.collapsed(
                        offset: _nameController.text.length);
                  }
                }),
                borderRadius: BorderRadius.circular(18),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 104,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? preset.defaultColor.withOpacity(0.18)
                        : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected ? preset.defaultColor : Colors.black12,
                      width: selected ? 2.5 : 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (preset.isSprite)
                        Image.asset(
                          preset.poseAsset('idle'),
                          width: 44,
                          height: 44,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.none,
                          gaplessPlayback: true,
                        )
                      else
                        Text(preset.emoji,
                            style: const TextStyle(fontSize: 28)),
                      const SizedBox(height: 4),
                      Text(
                        preset.nameFor(_isArabic),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Text(
          _isArabic
              ? 'شخصيات ألعاب مجانية (Kenney، رخصة CC0) مع ذكر المصدر داخل التطبيق. لا ندرج شخصيات كرتونية مشهورة محمية بحقوق دون إذن/ترخيص.'
              : 'Free game-style characters (Kenney, CC0 license) credited in the app. We don’t include famous copyrighted cartoon characters without permission/license.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 18),
        Text(
          _isArabic ? 'اختر لون الشخصية' : 'Choose a character color',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          runSpacing: 10,
          children: colors.map((color) {
            final selected = color.toARGB32() == _mascotColor.toARGB32();
            return Semantics(
              button: true,
              selected: selected,
              label: _isArabic ? 'لون الشخصية' : 'Character color',
              child: InkWell(
                onTap: () => setState(() => _mascotColor = color),
                customBorder: const CircleBorder(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: selected ? 52 : 46,
                  height: selected ? 52 : 46,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? AppColors.textPrimary : Colors.white,
                      width: selected ? 3 : 2,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: color.withOpacity(0.3),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded, color: Colors.white)
                      : null,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeaturePill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: AccessibleTheme.softSurfaceIcon(context)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SwitchListTile(
        secondary: Icon(icon, color: AccessibleTheme.softSurfaceIcon(context)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(description),
        ),
        value: value,
        onChanged: onChanged,
        contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
      ),
    );
  }
}
