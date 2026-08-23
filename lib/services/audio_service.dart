import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_tts/flutter_tts.dart';

/// Narrates one chapter at a time, at a speed the reader chooses.
///
/// A chapter is read from its recording in `assets/audio/` when the book ships
/// one, and spoken by the platform's text-to-speech engine when it does not —
/// the recordings are being added a chapter at a time, and a chapter without
/// one should still be able to speak.
///
/// The reader drives playback through callbacks rather than by awaiting
/// [play], so the UI can react the moment a chapter starts, advances, or is
/// interrupted. [onPosition] moves the progress line under a recording;
/// [onProgress] is what lets the text light up when the engine is speaking.
class AudioService {
  AudioService();

  /// The speeds offered to the reader, as multiples of the natural pace of
  /// whichever source is playing.
  static const List<double> speeds = <double>[0.5, 0.75, 1.0, 1.25, 1.5];

  /// The speed narration starts at. The recordings are read at a conversational
  /// clip, which is quicker than this book wants to be heard, so the reader
  /// opens at half pace.
  static const double defaultSpeed = 0.5;

  /// Where the recordings live, named by chapter number: `1.mp3` … `81.mp3`.
  /// A number with no file falls back to speech.
  static const String _audioFolder = 'audio';

  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();

  /// The player's event streams, held so they can be closed in [dispose].
  final List<StreamSubscription<Object?>> _events =
      <StreamSubscription<Object?>>[];

  /// Asset keys of the recordings this build actually carries.
  Set<String> _recordings = const <String>{};

  /// Whether on-device TTS is usable here. `false` on web, which has no
  /// reliable text-to-speech engine, and on any platform whose engine refuses
  /// to configure.
  bool _canSpeak = true;

  /// Whether narration — of either kind — is running.
  bool _playing = false;

  /// Whether the running narration is a recording rather than speech.
  bool _fromRecording = false;

  double _speed = defaultSpeed;

  /// The text handed to the speech engine, kept so a change of speed can pick
  /// the narration back up where it left off.
  String _text = '';

  /// Index into [_text] where the running utterance began. Non-zero only after
  /// [setSpeed] has restarted speech part-way through a chapter.
  int _utteranceStart = 0;

  /// Index into [_text] the engine is speaking right now.
  int _position = 0;

  /// True while [setSpeed] is stopping an utterance in order to start it again
  /// at the new pace, so that stop is not mistaken for the chapter ending.
  bool _restarting = false;

  Duration _elapsed = Duration.zero;
  Duration _total = Duration.zero;

  /// Whether the speech engine can be used at all.
  bool get canSpeak => _canSpeak;

  bool get isPlaying => _playing;

  /// The current speed, always one of [speeds].
  double get speed => _speed;

  /// Whether chapter [number] has a recording. When it does not, [play] falls
  /// back to the speech engine.
  bool hasRecording(int number) => _recordings.contains(_assetKey(number));

  /// Fires when narration begins.
  void Function()? onStart;

  /// Fires as the speech engine reaches each word, with the character range it
  /// is about to speak. Offsets index the text passed to [play].
  ///
  /// Only speech reports this — a recording has no word timing — and not every
  /// engine reports it at all; treat silence here as "no highlight" rather than
  /// an error.
  void Function(int start, int end)? onProgress;

  /// Fires as a recording plays, with how far in it is and how long it runs.
  /// [total] is [Duration.zero] until the file's duration is known.
  void Function(Duration elapsed, Duration total)? onPosition;

  /// Fires when narration finishes (naturally or after a stop).
  void Function()? onComplete;

  /// Fires when playback fails; [message] is the engine's error string.
  void Function(String message)? onError;

  /// Indexes the bundled recordings and prepares both engines. Calling this
  /// more than once is harmless.
  Future<void> init() async {
    await _loadRecordingIndex();
    await _initPlayer();
    await _initSpeech();
  }

  /// Narrates chapter [number]: its recording if there is one, otherwise
  /// [text] read aloud. Returns once playback has started for a recording, and
  /// once the utterance has finished for speech; either way completion arrives
  /// through [onComplete].
  Future<void> play({required int number, required String text}) async {
    if (hasRecording(number)) {
      await _playRecording(number);
      return;
    }
    await _speak(text);
  }

  /// Sets playback to the entry of [speeds] nearest [value].
  ///
  /// A recording changes pace where it stands. Speech cannot: neither engine
  /// can re-pace an utterance already in flight, so a running chapter is
  /// stopped and started again from the character being spoken — the pace
  /// changes within a moment, without losing your place.
  Future<void> setSpeed(double value) async {
    final double next = _nearestSpeed(value);
    if (next == _speed) {
      return;
    }
    _speed = next;

    if (_playing && _fromRecording) {
      try {
        await _player.setPlaybackRate(_speed);
      } catch (_) {
        // Ignore: the rate is set again the next time a chapter starts.
      }
      return;
    }
    if (_playing) {
      await _restartSpeech();
      return;
    }
    // Nothing is playing, so the new pace only has to be waiting for whatever
    // starts next.
    await _setSpeechRate();
  }

  /// Interrupts whatever is playing.
  Future<void> stop() async {
    _playing = false;
    _restarting = false;
    _utteranceStart = 0;
    _position = 0;
    _elapsed = Duration.zero;
    _total = Duration.zero;
    try {
      await _player.stop();
    } catch (_) {
      // Ignore: the platform already tore down its session.
    }
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore.
    }
  }

  /// Whether a Chinese voice is installed, for chapters that have to fall back
  /// to speech. Only Android exposes a reliable check; other platforms either
  /// ship one or surface an error when speaking.
  Future<bool> ensureChineseVoice() async {
    if (!_canSpeak) {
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

  /// Releases both engines. The instance must not be used afterwards.
  Future<void> dispose() async {
    _playing = false;
    onStart = null;
    onProgress = null;
    onPosition = null;
    onComplete = null;
    onError = null;
    for (final StreamSubscription<Object?> event in _events) {
      await event.cancel();
    }
    _events.clear();
    try {
      await _player.dispose();
    } catch (_) {
      // Ignore.
    }
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore.
    }
  }

  // --- Recordings ------------------------------------------------------------

  static String _assetKey(int number) => 'assets/$_audioFolder/$number.mp3';

  /// Reads the bundle's manifest once, so a missing chapter is a fact known
  /// before the play button is pressed rather than an error afterwards.
  Future<void> _loadRecordingIndex() async {
    try {
      final AssetManifest manifest =
          await AssetManifest.loadFromAssetBundle(rootBundle);
      _recordings = manifest
          .listAssets()
          .where((String key) => key.startsWith('assets/$_audioFolder/'))
          .toSet();
    } catch (_) {
      _recordings = const <String>{};
    }
  }

  Future<void> _initPlayer() async {
    try {
      // Keep the prepared source when a chapter ends, so playing it again does
      // not have to unpack the asset a second time.
      await _player.setReleaseMode(ReleaseMode.stop);
      _events.addAll(<StreamSubscription<Object?>>[
        _player.onDurationChanged.listen((Duration total) {
          _total = total;
          onPosition?.call(_elapsed, _total);
        }),
        _player.onPositionChanged.listen((Duration elapsed) {
          _elapsed = elapsed;
          onPosition?.call(_elapsed, _total);
        }),
        _player.onPlayerComplete.listen((_) {
          _playing = false;
          _elapsed = Duration.zero;
          onPosition?.call(_elapsed, _total);
          onComplete?.call();
        }),
      ]);
    } catch (_) {
      // Ignore: playing a chapter reports the failure through [onError].
    }
  }

  Future<void> _playRecording(int number) async {
    _fromRecording = true;
    _playing = true;
    _elapsed = Duration.zero;
    _total = Duration.zero;
    try {
      await _player.stop();
      // Asset paths here are relative to the bundle's `assets/` root.
      await _player.setSourceAsset('$_audioFolder/$number.mp3');
      await _player.setPlaybackRate(_speed);
      await _player.resume();
      onStart?.call();
    } catch (error) {
      _playing = false;
      onError?.call('$error');
    }
  }

  // --- Speech ----------------------------------------------------------------

  /// Sets the language, the pace, and the platform audio session.
  Future<void> _initSpeech() async {
    if (kIsWeb) {
      _canSpeak = false;
      return;
    }

    try {
      _tts.setStartHandler(() {
        _restarting = false;
        _playing = true;
        onStart?.call();
      });
      _tts.setProgressHandler((String text, int start, int end, String word) {
        // Offsets arrive relative to the utterance, which after a speed change
        // is only the tail of the chapter. Report them against the whole text.
        _position = _utteranceStart + start;
        onProgress?.call(_position, _utteranceStart + end);
      });
      _tts.setCompletionHandler(() {
        if (_restarting) {
          return;
        }
        _playing = false;
        onComplete?.call();
      });
      _tts.setCancelHandler(() {
        if (_restarting) {
          return;
        }
        _playing = false;
        onComplete?.call();
      });
      _tts.setErrorHandler((dynamic message) {
        _restarting = false;
        _playing = false;
        onError?.call('$message');
      });

      await _tts.setLanguage('zh-CN');
      await _tts.setSpeechRate(_engineRate(_speed));
      await _tts.setPitch(1.0);
      // Let `speak` resolve when the utterance finishes, and surface
      // completion through [onComplete].
      await _tts.awaitSpeakCompletion(true);

      // On iOS, use the `playback` session so narration is audible even when
      // the silent/ringer switch is on. (The player uses that category by
      // default, so only speech has to ask.)
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          const <IosTextToSpeechAudioCategoryOptions>[
            IosTextToSpeechAudioCategoryOptions.duckOthers,
          ],
        );
      }
    } catch (_) {
      _canSpeak = false;
    }
  }

  Future<void> _speak(String text) async {
    if (!_canSpeak || text.isEmpty) {
      return;
    }
    _fromRecording = false;
    _playing = true;
    _text = text;
    _utteranceStart = 0;
    _position = 0;
    await _tts.speak(text);
  }

  Future<void> _setSpeechRate() async {
    if (!_canSpeak) {
      return;
    }
    try {
      await _tts.setSpeechRate(_engineRate(_speed));
    } catch (_) {
      // Ignore: the rate is set again the next time a chapter is spoken.
    }
  }

  /// Stops the running utterance and speaks the rest of the chapter at the new
  /// pace, starting from the character that was being spoken.
  Future<void> _restartSpeech() async {
    final int resume = _position.clamp(0, _text.length);
    // Hold back the stop's completion callback: to the reader this is one
    // continuous narration, not a chapter that ended.
    _restarting = true;
    try {
      await _tts.stop();
      await _tts.setSpeechRate(_engineRate(_speed));
    } catch (error) {
      _restarting = false;
      _playing = false;
      onError?.call('$error');
      return;
    }
    _utteranceStart = resume;
    // Not awaited: `awaitSpeakCompletion` holds this future until the whole
    // chapter has been read, and the caller only asked for a change of pace.
    unawaited(_tts.speak(_text.substring(resume)));
  }

  /// The engine rate that reads at a natural, unhurried pace — what 1x means
  /// for speech.
  ///
  /// The two engines do not share a scale. iOS takes 0.0–1.0 with 0.5 as its
  /// default voice speed; on Android 1.0 is normal. A single number would be
  /// ordinary on one device and half speed on the other.
  static double get _naturalRate =>
      defaultTargetPlatform == TargetPlatform.iOS ? 0.5 : 1.0;

  /// [speed] expressed in the current engine's own units, held inside the
  /// range it accepts.
  static double _engineRate(double speed) {
    final bool ios = defaultTargetPlatform == TargetPlatform.iOS;
    return (_naturalRate * speed).clamp(0.05, ios ? 1.0 : 2.0);
  }

  static double _nearestSpeed(double value) => speeds.reduce(
        (double a, double b) => (a - value).abs() <= (b - value).abs() ? a : b,
      );
}
