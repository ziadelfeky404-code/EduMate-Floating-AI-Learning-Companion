enum CharacterState {
  idle,
  walking,
  running,
  pointing,
  talking,
  thinking,
  celebrating,
  encouraging,
  hinting;

  String get displayNameAr {
    switch (this) {
      case CharacterState.idle:
        return 'مستعد ومبتسم 😊';
      case CharacterState.walking:
        return 'يمشي بهدوء 🚶';
      case CharacterState.running:
        return 'يجري بحماس 🏃';
      case CharacterState.pointing:
        return 'يشير للنقطة المهمة 👈';
      case CharacterState.talking:
        return 'يشرح ويتحدث 🗣️';
      case CharacterState.thinking:
        return 'يفكر معك بتركيز 🤔';
      case CharacterState.celebrating:
        return 'يحتفل بالبطل! 🎉';
      case CharacterState.encouraging:
        return 'يشجعك: حاول مجدداً! ❤️';
      case CharacterState.hinting:
        return 'يقدم تلميحاً ذكياً 💡';
    }
  }

  String get displayNameEn {
    switch (this) {
      case CharacterState.idle:
        return 'Ready & Smiling 😊';
      case CharacterState.walking:
        return 'Walking Calmly 🚶';
      case CharacterState.running:
        return 'Running Energetically 🏃';
      case CharacterState.pointing:
        return 'Pointing at Target 👈';
      case CharacterState.talking:
        return 'Talking & Explaining 🗣️';
      case CharacterState.thinking:
        return 'Thinking Deeply 🤔';
      case CharacterState.celebrating:
        return 'Celebrating Success! 🎉';
      case CharacterState.encouraging:
        return 'Encouraging: Try Again! ❤️';
      case CharacterState.hinting:
        return 'Giving a Smart Hint 💡';
    }
  }
}
