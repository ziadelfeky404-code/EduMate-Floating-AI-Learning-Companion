import 'package:flutter/material.dart';

class MascotCharacter {
  final String id;
  final String nameAr;
  final String nameEn;
  final Color defaultColor;
  /// Folder name under assets/characters/ containing pose PNGs
  /// (idle, walk1, walk2, jump, cheer1, cheer2, talk, stand, duck, fall, hurt, swim1, swim2).
  final String? spriteFolder;
  final String emoji;

  const MascotCharacter({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.defaultColor,
    this.spriteFolder,
    this.emoji = '🌟',
  });

  bool get isSprite => spriteFolder != null;

  String nameFor(bool isArabic) => isArabic ? nameAr : nameEn;

  String poseAsset(String pose) => 'assets/characters/$spriteFolder/$pose.png';

  /// Game-like sprite characters (Kenney "Platformer Characters", CC0).
  static const List<MascotCharacter> presets = [
    MascotCharacter(
      id: 'adventurer',
      nameAr: 'مغامر',
      nameEn: 'Migo',
      defaultColor: Color(0xFF42A5F5),
      spriteFolder: 'adventurer',
      emoji: '🧭',
    ),
    MascotCharacter(
      id: 'hero',
      nameAr: 'بطل',
      nameEn: 'Hero',
      defaultColor: Color(0xFF66BB6A),
      spriteFolder: 'player',
      emoji: '🦸',
    ),
    MascotCharacter(
      id: 'lina',
      nameAr: 'لينا',
      nameEn: 'Lina',
      defaultColor: Color(0xFFEF5350),
      spriteFolder: 'female',
      emoji: '⭐',
    ),
    MascotCharacter(
      id: 'guard',
      nameAr: 'حارس',
      nameEn: 'Guard',
      defaultColor: Color(0xFF8D6E63),
      spriteFolder: 'soldier',
      emoji: '🛡️',
    ),
  ];

  static MascotCharacter fromId(String? id) {
    for (final p in presets) {
      if (p.id == id) return p;
    }
    return presets.first;
  }
}
