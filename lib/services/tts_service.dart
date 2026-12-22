import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/word.dart';

class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  AccentType _accent = AccentType.us;
  bool _slow = false;

  Future<void> init({AccentType accent = AccentType.us, bool slow = false}) async {
    _accent = accent;
    _slow = slow;
    if (_initialized) {
      await _applyConfig();
      return;
    }
    try {
      await _tts.awaitSpeakCompletion(false);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _applyConfig();
      _initialized = true;
    } catch (e) {
      debugPrint('TTS init error: $e');
    }
  }

  Future<void> configure({required AccentType accent, required bool slow}) async {
    _accent = accent;
    _slow = slow;
    await _applyConfig();
  }

  Future<void> _applyConfig() async {
    try {
      await _tts.setLanguage(_accent.locale);
      // flutter_tts Android speech rate: ~0.5 is normal, ~0.35 is slow & clear.
      await _tts.setSpeechRate(_slow ? 0.34 : 0.48);
    } catch (e) {
      debugPrint('TTS config error: $e');
    }
  }

  Future<void> speakWord(String word, {bool? slowOverride}) async {
    final text = word.trim();
    if (text.isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setLanguage(_accent.locale);
      final useSlow = slowOverride ?? _slow;
      await _tts.setSpeechRate(useSlow ? 0.32 : 0.48);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speakWord error: $e');
    }
  }

  Future<void> speakSentence(String sentence, {bool? slowOverride}) async {
    final text = sentence.trim();
    if (text.isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setLanguage(_accent.locale);
      final useSlow = slowOverride ?? _slow;
      await _tts.setSpeechRate(useSlow ? 0.34 : 0.46);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speakSentence error: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
