class LessonBlock {
  final String text;
  final double x;
  final double y;
  final double width;
  final double height;

  const LessonBlock({
    required this.text,
    this.x = 0,
    this.y = 0,
    this.width = 0,
    this.height = 0,
  });
}

class LessonContent {
  final String title;
  final String fullText;
  final List<LessonBlock> blocks;
  final DateTime capturedAt;
  final bool isUserPermissionGranted;

  const LessonContent({
    required this.title,
    required this.fullText,
    this.blocks = const [],
    required this.capturedAt,
    required this.isUserPermissionGranted,
  });

  /// Factory for sample educational content (science / Arabic language)
  factory LessonContent.sample() {
    return LessonContent(
      title: 'درس العلوم: دورة المياه في الطبيعة',
      fullText:
          'تسخن أشعة الشمس مياه البحار والمحيطات فيتحول الماء إلى بخار يصعد إلى السماء (التبخر). يتجمع البخار ويكون السحب (التكثف)، ثم تسقط الأمطار (الهطول).',
      blocks: const [
        LessonBlock(text: 'التبخر: صعود الماء الساخن إلى السماء كبخار'),
        LessonBlock(text: 'التكثف: تجمع البخار في الهواء لتكوين السحب'),
        LessonBlock(text: 'الهطول: تساقط الأمطار أو الثلوج على الأرض'),
      ],
      capturedAt: DateTime.now(),
      isUserPermissionGranted: true,
    );
  }
}
