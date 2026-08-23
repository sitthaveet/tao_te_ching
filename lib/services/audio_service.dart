import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Wraps platform text-to-speech so the reader can narrate a chapter's
/// Simplified Chinese text aloud.
///
/// The reader drives playback through callbacks rather than by awaiting
/// [speak], so the UI can react the moment a chapter starts, advances, or is
/// interrupted. [onProgress] is what lets the text light up as it is read.
class AudioService {
  AudioService();

  final FlutterTts _tts = FlutterTts();

  /// Whether on-device TTS is usable on this platform. `false` on web, which
  /// has no reliable text-to-speech engine.
  bool _supported = true;

  /// Whether a synthesis session is currently running.
  bool _speaking = false;

  bool get supported => _supported;
  bool get isSpeaking => _speaking;

  /// Fires when a synthesis session begins.
  void Function()? onStart;

  /// Fires as the engine reaches each word, with the character range it is
  /// about to speak. Offsets index the string passed to [speak].
  ///
  /// Not every engine reports progress; treat silence here as "no highlight"
  /// rather than an error.
  void Function(int start, int end)? onProgress;

  /// Fires when a synthesis session finishes (naturally or after a stop).
  void Function()? onComplete;

  /// Fires when synthesis fails; [message] is the engine's error string.
  void Function(String message)? onError;

  /// Sets the language, a calm pace, and the platform audio session. Calling
  /// this more than once is harmless.
  Future<void> init() async {
    if (kIsWeb) {
      _supported = false;
      return;
    }

    try {
      _tts.setStartHandler(() {
        _speaking = true;
        onStart?.call();
      });
      _tts.setProgressHandler((String text, int start, int end, String word) {
        onProgress?.call(start, end);
      });
      _tts.setCompletionHandler(() {
        _speaking = false;
        onComplete?.call();
      });
      _tts.setCancelHandler(() {
        _speaking = false;
        onComplete?.call();
      });
      _tts.setErrorHandler((dynamic message) {
        _speaking = false;
        onError?.call('$message');
      });

      await _tts.setLanguage('zh-CN');
      // 0.5 — a slower, calmer pace suited to a meditative text.
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      // Let `speak` resolve when the utterance finishes, and surface
      // completion through [onComplete].
      await _tts.awaitSpeakCompletion(true);

      // On iOS, use the `playback` session so narration is audible even when
      // the silent/ringer switch is on.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          const <IosTextToSpeechAudioCategoryOptions>[
            IosTextToSpeechAudioCategoryOptions.duckOthers,
          ],
        );
      }
    } catch (_) {
      _supported = false;
    }
  }

  /// Whether a Chinese voice is installed. Only Android exposes a reliable
  /// check; other platforms either ship one or surface an error when speaking.
  Future<bool> ensureChineseVoice() async {
    if (!_supported) {
      return false;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final dynamic available = await _tts.isLanguageAvailable('zh-CN');
        return available == true;
      } catch (_) {
        return false;
      }
    }
    return true;
  }

  /// Speaks [text], which should already be set to the desired language.
  /// Returns as soon as the utterance starts; completion arrives via
  /// [onComplete].
  Future<void> speak(String text) async {
    if (!_supported || text.isEmpty) {
      return;
    }
    await _tts.speak(text);
  }

  /// Interrupts any in-progress utterance.
  Future<void> stop() async {
    _speaking = false;
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore: the platform already tore down its session.
    }
  }

  /// Releases the engine. The instance must not be used afterwards.
  Future<void> dispose() async {
    _speaking = false;
    onStart = null;
    onProgress = null;
    onComplete = null;
    onError = null;
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore.
    }
  }
}
