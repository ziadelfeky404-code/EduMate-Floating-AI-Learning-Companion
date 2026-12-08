enum CharacterState {
  idle,
  walking,
  running,
  thinking,
  pointingLeft,
  pointingRight,
  talking,
  celebrating,
  encouraging,
  sleeping;

  String get animationName => switch (this) {
        CharacterState.pointingLeft => 'pointing_left',
        CharacterState.pointingRight => 'pointing_right',
        _ => name,
      };

  int get riveStateValue => switch (this) {
        CharacterState.idle => 0,
        CharacterState.walking => 1,
        CharacterState.running => 2,
        CharacterState.thinking => 3,
        CharacterState.pointingLeft => 4,
        CharacterState.pointingRight => 5,
        CharacterState.talking => 6,
        CharacterState.celebrating => 7,
        CharacterState.encouraging => 8,
        CharacterState.sleeping => 9,
      };

  String get displayNameAr => switch (this) {
        CharacterState.idle => 'مستعد ومبتسم 😊',
        CharacterState.walking => 'يمشي بهدوء 🚶',
        CharacterState.running => 'يجري بحماس 🏃',
        CharacterState.thinking => 'يفكر معك بتركيز 🤔',
        CharacterState.pointingLeft => 'يشير إلى اليسار 👈',
        CharacterState.pointingRight => 'يشير إلى اليمين 👉',
        CharacterState.talking => 'يشرح ويتحدث 🗣️',
        CharacterState.celebrating => 'يحتفل بالبطل! 🎉',
        CharacterState.encouraging => 'يشجعك: حاول مجدداً! ❤️',
        CharacterState.sleeping => 'يأخذ قسطاً من الراحة 😴',
      };

  String get displayNameEn => switch (this) {
        CharacterState.idle => 'Ready & Smiling 😊',
        CharacterState.walking => 'Walking Calmly 🚶',
        CharacterState.running => 'Running Energetically 🏃',
        CharacterState.thinking => 'Thinking Deeply 🤔',
        CharacterState.pointingLeft => 'Pointing Left 👈',
        CharacterState.pointingRight => 'Pointing Right 👉',
        CharacterState.talking => 'Talking & Explaining 🗣️',
        CharacterState.celebrating => 'Celebrating Success! 🎉',
        CharacterState.encouraging => 'Encouraging: Try Again! ❤️',
        CharacterState.sleeping => 'Sleeping 😴',
      };

  static CharacterState? tryParse(String value) {
    final normalized =
        value.trim().toLowerCase().replaceAll(RegExp(r'[-_\s]'), '');
    return switch (normalized) {
      'idle' => CharacterState.idle,
      'walking' => CharacterState.walking,
      'running' => CharacterState.running,
      'thinking' => CharacterState.thinking,
      'pointing' || 'pointingleft' => CharacterState.pointingLeft,
      'pointingright' || 'hinting' => CharacterState.pointingRight,
      'talking' => CharacterState.talking,
      'celebrating' => CharacterState.celebrating,
      'encouraging' => CharacterState.encouraging,
      'sleeping' => CharacterState.sleeping,
      _ => null,
    };
  }
}
