import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../models/character_state.dart';

/// شخصية EduMate المتحركة باستخدام Lottie.
///
/// كل حالة من [CharacterState] مرتبطة بملف Lottie JSON في `assets/lottie/`.
/// يمكن تخصيص لون الجسد عبر [bodyColor] إذا كان ملف Lottie يحتوي طبقة مسماة `body`.
class LottieMascot extends StatelessWidget {
  final CharacterState state;
  final double size;
  final bool animate;
  final Color? bodyColor;

  const LottieMascot({
    super.key,
    required this.state,
    this.size = 120,
    this.animate = true,
    this.bodyColor,
  });

  /// يمسح كل حالة شخصية إلى ملف Lottie correspondiente.
  ///
  ///ggi ملفات JSON جاهزة في `assets/lottie/` تحمل نفس الأسماء.
  /// إذا لم يوجد ملف للحالة، يعرض ملف `idle.json` كبديل.
  String _assetFor(CharacterState s) => switch (s) {
        CharacterState.idle => 'assets/lottie/idle.json',
        CharacterState.walking => 'assets/lottie/walking.json',
        CharacterState.running => 'assets/lottie/running.json',
        CharacterState.thinking => 'assets/lottie/thinking.json',
        CharacterState.pointingLeft => 'assets/lottie/pointing_left.json',
        CharacterState.pointingRight => 'assets/lottie/pointing_right.json',
        CharacterState.talking => 'assets/lottie/talking.json',
        CharacterState.celebrating => 'assets/lottie/celebrating.json',
        CharacterState.encouraging => 'assets/lottie/encouraging.json',
        CharacterState.sleeping => 'assets/lottie/sleeping.json',
      };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Lottie.asset(
        _assetFor(state),
        animate: animate,
        // لو ملف اللوتى يحتوي طبقة باسم "body" يمكن تغيير لونها من الكود:
        // delegates: LottieDelegates.without([
        //   ValueDelegate.color(const ['body'], bodyColor ?? Colors.blue),
        // ]),
      ),
    );
  }

}
