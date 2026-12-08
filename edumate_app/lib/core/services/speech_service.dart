import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Speaks the mascot's Arabic lines out loud.
///
/// Platform text-to-speech is best effort: some devices have no Arabic voice.
/// When that happens we still keep the captions, and speaking simply produces
/// no sound instead of breaking the tutor flow.
class SpeechService {
  final FlutterTts _tts = FlutterTts();
  bool _enabled = true;
  bool _initialized = false;
  String? _lastSpoken;

  /// يُستدعى عندما يبدأ النطق فعلياً (لتحويل حالة الشخصية إلى `talking`).
  VoidCallback? onSpeechStart;
  /// يُستدعى عندما ينتهي النطق (لإعادة الحالة إلى `idle` أو سابقة لها).
  VoidCallback? onSpeechComplete;

  bool get enabled => _enabled;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      await _tts.awaitSpeakCompletion(false);
      _tts.setStartHandler(() {
        onSpeechStart?.call();
      });
      _tts.setCompletionHandler(() {
        onSpeechComplete?.call();
      });
      // Slow, clear, child-friendly delivery. Device voices vary a lot; this
      // aims for clarity rather than speed.
      await _tts.setSpeechRate(0.42);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.02);
      await _selectArabicVoice();
    } catch (error) {
      debugPrint('EduMate TTS initialization failed: $error');
    }
  }

  Future<void> _selectArabicVoice() async {
    try {
      final rawVoices = await _tts.getVoices;
      final voices = (rawVoices as List?) ?? const [];

      Map? bestEgyptian;
      Map? bestArabic;
      for (final voice in voices) {
        if (voice is! Map) continue;
        final localeRaw = voice['locale']?.toString() ?? '';
        final locale = localeRaw.toLowerCase().replaceAll('_', '-');
        final name = (voice['name']?.toString() ?? '').toLowerCase();
        final isArabic = locale.startsWith('ar') || name.contains('arab');
        if (!isArabic) continue;
        bestArabic ??= voice;
        final isEgyptian = locale == 'ar-eg' ||
            locale.startsWith('ar-eg-') ||
            name.contains('egypt') ||
            name.contains('masri') ||
            name.contains('ar-eg');
        if (isEgyptian) {
          // Prefer "enhanced"/"premium"/"network" voices when present.
          final quality = name;
          final isBetter = bestEgyptian == null ||
              quality.contains('enhanced') ||
              quality.contains('premium') ||
              quality.contains('neural') ||
              quality.contains('natural');
          if (isBetter) bestEgyptian = voice;
        }
      }

      final chosen = bestEgyptian ?? bestArabic;
      if (chosen != null) {
        final name = chosen['name']?.toString();
        final locale = chosen['locale']?.toString() ?? 'ar-EG';
        if (name != null && name.isNotEmpty) {
          await _tts.setVoice({'name': name, 'locale': locale});
        }
        await _tts.setLanguage(bestEgyptian != null ? 'ar-EG' : locale);
        return;
      }
    } catch (error) {
      debugPrint('EduMate TTS voice selection failed: $error');
    }
    // Prefer Egyptian Arabic by default; device may still fall back.
    await _tts.setLanguage('ar-EG');
  }

  void setEnabled(bool value) {
    _enabled = value;
    if (!value) {
      _tts.stop();
      _lastSpoken = null;
    }
  }

  /// Speaks [text] once. Repeated calls with the same text are ignored so a
  /// UI rebuild cannot make the mascot repeat itself.
  Future<void> speak(String text) async {
    if (!_enabled) return;
    final clean = _cleanForSpeech(text);
    if (clean.isEmpty || clean == _lastSpoken) return;
    _lastSpoken = clean;
    try {
      await initialize();
      await _tts.stop();
      // Speak in short chunks to reduce engine glitches on long Arabic text.
      final chunks = _splitForSpeech(clean);
      for (final chunk in chunks) {
        if (!_enabled) break;
        await _tts.speak(chunk);
      }
    } catch (error) {
      debugPrint('EduMate TTS speak failed: $error');
    }
  }

  Future<void> stop() async {
    _lastSpoken = null;
    try {
      await _tts.stop();
    } catch (error) {
      debugPrint('EduMate TTS stop failed: $error');
    }
  }

  /// Remove emoji/decorative glyphs and normalize text for clearer speech.
  String _cleanForSpeech(String text) {
    var clean = text.replaceAll(
      RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}]', unicode: true),
      ' ',
    );
    // Make common symbols readable in Arabic TTS.
    clean = clean
        .replaceAll('PDF', 'بي دي إف')
        .replaceAll('OCR', 'التعرّف على النص')
        .replaceAll('%', ' في المية ')
        .replaceAll('/', ' على ')
        .replaceAll('&', ' و ')
        .replaceAll('+', ' زائد ')
        .replaceAll('=', ' يساوي ');
    // Remove awkward punctuation runs that can make TTS stutter.
    clean = clean.replaceAll(RegExp(r'[•*_#`~|<>]+'), ' ');
    clean = clean.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean;
  }

  List<String> _splitForSpeech(String text) {
    const maxLen = 160;
    if (text.length <= maxLen) return [text];
    final rawParts = text
        .split(RegExp(r'(?<=[\.\!\؟\?\n،,])\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final chunks = <String>[];
    var current = '';
    for (final part in rawParts.isEmpty ? [text] : rawParts) {
      if (part.length > maxLen) {
        if (current.isNotEmpty) {
          chunks.add(current.trim());
          current = '';
        }
        for (var i = 0; i < part.length; i += maxLen) {
          final end = (i + maxLen < part.length) ? i + maxLen : part.length;
          chunks.add(part.substring(i, end).trim());
        }
        continue;
      }
      final candidate = current.isEmpty ? part : '$current $part';
      if (candidate.length > maxLen) {
        if (current.isNotEmpty) chunks.add(current.trim());
        current = part;
      } else {
        current = candidate;
      }
    }
    if (current.isNotEmpty) chunks.add(current.trim());
    return chunks.where((e) => e.isNotEmpty).toList();
  }
}
