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
///
/// A recording can also be moved through with [seekTo]. Speech cannot: an
/// utterance has no timeline to move along, only the words as they come.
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

  /// Whether narration is held part-way through a chapter, waiting for [play]
  /// to pick it back up.
  bool _paused = false;

  /// The chapter that is playing or paused, so a pause can only be resumed by
  /// the chapter it belongs to. Null before the first [play] and after [stop].
  int? _number;

  /// Whether the running narration is a recording rather than speech.
  bool _fromRecording = false;

  double _speed = defaultSpeed;

  /// The text handed to the speech engine, kept so a change of speed, or a
  /// pause, can pick the narration back up where it left off.
  String _text = '';

  /// Index into [_text] where the running utterance began. Non-zero only when
  /// speech was picked back up part-way through a chapter, after a pause or a
  /// change of pace.
  int _utteranceStart = 0;

  /// Index into [_text] the engine is speaking right now.
  int _position = 0;

  /// Index into [_text] where paused speech is to be picked up again.
  int _resumeAt = 0;

  /// True while an utterance is being stopped in order to be continued — at a
  /// new pace, or after a pause — so that stop is not mistaken for the chapter
  /// ending. Cleared when the next utterance starts.
  bool _interrupting = false;

  Duration _elapsed = Duration.zero;
  Duration _total = Duration.zero;

  /// Whether the speech engine can be used at all.
  bool get canSpeak => _canSpeak;

  bool get isPlaying => _playing;

  /// Whether narration is paused part-way through a chapter. The next [play]
  /// of that chapter carries on from where it stopped.
  bool get isPaused => _paused;

  /// The current speed, always one of [speeds].
  double get speed => _speed;

  /// Whether the chapter in hand can be moved through with [seekTo]. True only
  /// for a recording whose length the player has reported — speech has no
  /// timeline, and a recording's length is not known until it is loaded.
  bool get canSeek => _fromRecording && _total > Duration.zero;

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
  /// [text] read aloud.
  ///
  /// A chapter [pause]d part-way through carries on from where it stopped;
  /// anything else begins at the top of the chapter. Returns once playback has
  /// started for a recording, and once the utterance has finished for speech;
  /// either way completion arrives through [onComplete].
  Future<void> play({required int number, required String text}) async {
    if (_paused && number == _number) {
      await _resume();
      return;
    }
    _number = number;
    if (hasRecording(number)) {
      await _playRecording(number);
      return;
    }
    await _speak(text);
  }

  /// Holds narration where it stands. The chapter keeps its place, so the next
  /// [play] of it continues rather than starting over.
  ///
  /// A recording simply pauses. Speech cannot be held mid-utterance by either
  /// engine, so it is stopped and — on resuming — spoken again from the
  /// character it had reached, the same way a change of pace is handled.
  Future<void> pause() async {
    if (!_playing) {
      return;
    }
    _playing = false;
    _paused = true;
    if (_fromRecording) {
      try {
        await _player.pause();
      } catch (_) {
        // Ignore: the player keeps its position either way.
      }
      return;
    }
    await _pauseSpeech();
  }

  Future<void> _resume() async {
    _paused = false;
    if (_fromRecording) {
      await _resumeRecording();
      return;
    }
    await _resumeSpeech();
  }

  /// Moves the playing recording to [position], counted from the start of the
  /// chapter. Positions outside the recording are pulled back inside it.
  ///
  /// The new position is reported through [onPosition] straight away rather
  /// than waiting on the player, so the progress line follows the reader's
  /// finger instead of trailing a channel round-trip behind it.
  ///
  /// Seeking a chapter that is not running leaves it held at the new position,
  /// the same as a [pause] there: the next [play] of it carries on from the
  /// point chosen rather than starting the chapter again.
  Future<void> seekTo(Duration position) async {
    if (!canSeek) {
      return;
    }
    final Duration target = position < Duration.zero
        ? Duration.zero
        : (position > _total ? _total : position);
    _elapsed = target;
    onPosition?.call(_elapsed, _total);
    if (!_playing) {
      _paused = true;
    }
    try {
      await _player.seek(target);
    } catch (_) {
      // Ignore: the position asked for is already the one being shown, and the
      // player is left wherever it stands.
    }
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
    // Nothing is running — idle, or a chapter waiting on a pause — so the new
    // pace only has to be there for whatever starts, or carries on, next.
    await _setSpeechRate();
  }

  /// Interrupts whatever is playing.
  Future<void> stop() async {
    _playing = false;
    _paused = false;
    _number = null;
    _interrupting = false;
    _utteranceStart = 0;
    _position = 0;
    _resumeAt = 0;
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

  /// Lets a paused recording carry on. The pace is set again first, in case it
  /// was changed while the chapter was waiting.
  Future<void> _resumeRecording() async {
    _playing = true;
    try {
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
        _interrupting = false;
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
        if (_interrupting) {
          return;
        }
        _playing = false;
        onComplete?.call();
      });
      _tts.setCancelHandler(() {
        if (_interrupting) {
          return;
        }
        _playing = false;
        onComplete?.call();
      });
      _tts.setErrorHandler((dynamic message) {
        _interrupting = false;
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
    _interrupting = false;
    _text = text;
    _utteranceStart = 0;
    _position = 0;
    _resumeAt = 0;
    await _tts.speak(text);
  }

  /// Stops the running utterance, remembering the character it had reached.
  Future<void> _pauseSpeech() async {
    // Hold back the stop's completion callback: to the reader the chapter is
    // waiting, not finished.
    _interrupting = true;
    _resumeAt = _position.clamp(0, _text.length);
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore: the engine falls silent either way, and the place to pick the
      // chapter back up is already noted.
    }
  }

  /// Speaks the rest of the chapter, from where [_pauseSpeech] left off.
  Future<void> _resumeSpeech() async {
    if (!_canSpeak) {
      return;
    }
    final String rest = _text.substring(_resumeAt);
    if (rest.isEmpty) {
      // Paused on the last word: there is nothing left to read.
      _playing = false;
      onComplete?.call();
      return;
    }
    _playing = true;
    _utteranceStart = _resumeAt;
    await _tts.speak(rest);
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
    _interrupting = true;
    try {
      await _tts.stop();
      await _tts.setSpeechRate(_engineRate(_speed));
    } catch (error) {
      _interrupting = false;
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
