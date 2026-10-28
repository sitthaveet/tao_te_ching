import 'dart:async';

import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../services/audio_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Width at which the two languages stop being stacked and sit side by side.
const double _wideBreakpoint = 700;

/// How far one tap of a skip button moves the recording. The two buttons wear
/// `Icons.replay_5` and `Icons.forward_5`, so this cannot change on its own.
const Duration _skipStep = Duration(seconds: 5);

/// Reads one chapter, with the classical Chinese and the English translation
/// held in a single scroll, and on-device narration of the Chinese.
class ReadingScreen extends StatefulWidget {
  const ReadingScreen({
    super.key,
    required this.chapters,
    required this.initialIndex,
  });

  /// Every chapter, so paging never reloads the asset bundle.
  final List<Chapter> chapters;

  /// The chapter to open first.
  final int initialIndex;

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  late final PageController _pager;
  late final AudioService _audio;

  /// Completes once the engine's language and rate are configured, so the
  /// first play never races the setup started in [initState].
  late final Future<void> _audioReady;

  late int _index;

  /// Whether narration is running. Driven by the [AudioService] callbacks so
  /// the UI stays in step with the engine.
  bool _isPlaying = false;

  /// The character range of the current chapter the engine is speaking right
  /// now, or null when nothing is being narrated. Indexes [Chapter.chinese].
  ({int start, int end})? _spoken;

  /// How far into the current chapter's recording playback has reached, and
  /// how long that recording runs. Both stay at zero while the speech engine
  /// reads a chapter that has no recording yet — there the text itself shows
  /// where the narration is.
  Duration _elapsed = Duration.zero;
  Duration _total = Duration.zero;

  /// The recording's position as a fraction, or null when there is no
  /// recording playing to draw a line for.
  double? get _progress => _total > Duration.zero
      ? (_elapsed.inMilliseconds / _total.inMilliseconds).clamp(0.0, 1.0)
      : null;

  Chapter get _chapter => widget.chapters[_index];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _pager = PageController(initialPage: _index);
    _audio = AudioService()
      ..onStart = _onStart
      ..onProgress = _onProgress
      ..onPosition = _onPosition
      ..onComplete = _onComplete
      ..onError = _onError;
    _audioReady = _audio.init();
  }

  @override
  void dispose() {
    _audio.dispose();
    _pager.dispose();
    super.dispose();
  }

  void _onStart() {
    if (mounted) {
      setState(() => _isPlaying = true);
    }
  }

  void _onProgress(int start, int end) {
    if (mounted) {
      setState(() => _spoken = (start: start, end: end));
    }
  }

  void _onPosition(Duration elapsed, Duration total) {
    if (mounted) {
      setState(() {
        _elapsed = elapsed;
        _total = total;
      });
    }
  }

  void _onComplete() {
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _spoken = null;
        _elapsed = Duration.zero;
      });
    }
  }

  void _onError(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isPlaying = false;
      _spoken = null;
      _elapsed = Duration.zero;
    });
    _notice('Narration stopped: $message');
  }

  void _onPageChanged(int index) {
    // Never let the previous chapter keep reading into the new one.
    _audio.stop();
    setState(() {
      _index = index;
      _isPlaying = false;
      _spoken = null;
      _elapsed = Duration.zero;
      _total = Duration.zero;
    });
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.chapters.length) {
      return;
    }
    _pager.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _togglePlay() async {
    if (_isPlaying) {
      // Hold the chapter rather than end it: the highlighted words and the
      // progress line stay where they are, marking the place the next tap
      // carries on from.
      await _audio.pause();
      if (mounted) {
        setState(() => _isPlaying = false);
      }
      return;
    }

    // Make sure the recordings are indexed and both engines are configured
    // before anything is asked to play.
    await _audioReady;

    // A chapter whose recording has not been added yet falls back to the
    // speech engine, which needs a voice this device may not have.
    if (!_audio.hasRecording(_chapter.number)) {
      if (!_audio.canSpeak) {
        _notice('This device cannot read the text aloud.');
        return;
      }
      final bool hasVoice = await _audio.ensureChineseVoice();
      if (!mounted) {
        return;
      }
      if (!hasVoice) {
        _notice('No Chinese voice is installed. Add one in system settings.');
        return;
      }
    }

    // Flip to "stop" straight away so a second tap interrupts playback rather
    // than starting a duplicate one during the engine's start delay.
    setState(() => _isPlaying = true);
    await _audio.play(number: _chapter.number, text: _chapter.chinese);
  }

  /// Moves the recording to [fraction] of its length — where the reader let go
  /// of the progress line.
  Future<void> _seek(double fraction) async {
    if (_total <= Duration.zero) {
      return;
    }
    await _seekTo(_total * fraction.clamp(0.0, 1.0));
  }

  /// Moves the recording [offset] from where it stands: one tap of a skip
  /// button. The ends of the chapter hold it, so skipping back near the
  /// opening rewinds to the start rather than past it.
  Future<void> _skip(Duration offset) async {
    if (_total <= Duration.zero) {
      return;
    }
    final Duration target = _elapsed + offset;
    await _seekTo(
      target < Duration.zero
          ? Duration.zero
          : (target > _total ? _total : target),
    );
  }

  /// Moves the recording to [target].
  ///
  /// The elapsed time is set here as well as in the service so the line holds
  /// the point chosen while the player catches up, rather than springing back
  /// to the last position it reported.
  Future<void> _seekTo(Duration target) async {
    setState(() => _elapsed = target);
    await _audio.seekTo(target);
  }

  void _setSpeed(double speed) {
    // The service applies the new pace itself — to a recording where it
    // stands, to speech by picking the chapter back up. The label here only
    // has to catch up with it, and [AudioService.speed] is set before the
    // first await inside.
    unawaited(_audio.setSpeed(speed));
    setState(() {});
  }

  void _notice(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color tide = AppColors.tide(_chapter.tide, theme.brightness);

    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                '${_chapter.number} / ${widget.chapters.length}',
                style: AppTextStyles.figure.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: PageView.builder(
                controller: _pager,
                onPageChanged: _onPageChanged,
                itemCount: widget.chapters.length,
                itemBuilder: (BuildContext context, int index) {
                  final Chapter chapter = widget.chapters[index];
                  return _ChapterPage(
                    chapter: chapter,
                    // Only the chapter on screen is ever being narrated.
                    spoken: index == _index ? _spoken : null,
                    tide: AppColors.tide(chapter.tide, theme.brightness),
                  );
                },
              ),
            ),
            _PlayerBar(
              isPlaying: _isPlaying,
              tide: tide,
              progress: _progress,
              speed: _audio.speed,
              canGoPrevious: _index > 0,
              canGoNext: _index < widget.chapters.length - 1,
              onPrevious: () => _goTo(_index - 1),
              onTogglePlay: _togglePlay,
              onNext: () => _goTo(_index + 1),
              onSeek: _seek,
              // Only a recording has a timeline to skip along — the same thing
              // that decides whether the progress line can be taken hold of.
              canSkip: _progress != null,
              onSkipBack: () => _skip(-_skipStep),
              onSkipForward: () => _skip(_skipStep),
              onSpeedChanged: _setSpeed,
            ),
          ],
        ),
      ),
    );
  }
}

/// One chapter: both languages in a single scroll, side by side when there is
/// room and stacked when there is not.
///
/// The two languages share one scroll position deliberately. They are one text
/// in two scripts, and letting them scroll apart loses the only relationship
/// that matters — which passage you are looking at.
class _ChapterPage extends StatelessWidget {
  const _ChapterPage({
    required this.chapter,
    required this.spoken,
    required this.tide,
  });

  final Chapter chapter;
  final ({int start, int end})? spoken;
  final Color tide;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= _wideBreakpoint;
        final double scale = wide ? 1.06 : 1;
        final ColorScheme colors = Theme.of(context).colorScheme;

        final Widget source = _Source(
          chapter: chapter,
          spoken: spoken,
          tide: tide,
          scale: scale,
        );
        final Widget translation = Text(
          chapter.english,
          style: AppTextStyles.chapterTranslation(scale)
              .copyWith(color: colors.onSurfaceVariant),
        );

        // Top-aligned, not centred: a short chapter and a long one should
        // both begin at the same place on the page.
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            // One selection across both languages, so a passage and its
            // translation can be taken together. A long press starts it and
            // raises Copy; dragging to select is a mouse gesture, so the
            // swipe between chapters is left alone.
            child: SelectionArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(24, wide ? 20 : 8, 24, 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      chapter.chineseTitle,
                      style: AppTextStyles.chapterTitle.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, color: colors.outlineVariant),
                    SizedBox(height: wide ? 30 : 24),
                    wide
                        // The rule between the columns has to span
                        // whichever language runs longer, so the row is
                        // measured before it is laid out. One chapter's
                        // worth of text makes that cheap.
                        ? IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Expanded(flex: 5, child: source),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 28,
                                  ),
                                  child: VerticalDivider(
                                    width: 1,
                                    color: colors.outlineVariant,
                                  ),
                                ),
                                Expanded(flex: 6, child: translation),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              source,
                              const SizedBox(height: 26),
                              Divider(height: 1, color: colors.outlineVariant),
                              const SizedBox(height: 26),
                              translation,
                            ],
                          ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The classical text, inking in as it is narrated.
///
/// While the engine reads, the characters it has already spoken stand at full
/// strength, the words ahead sit back, and the one being spoken carries the
/// chapter's wave colour — water crossing the page rather than a cursor.
///
/// Only colour changes. Weight lives on the font's `wght` axis and moving it
/// would change each glyph's advance, so the paragraph would re-wrap on every
/// progress event; and the words ahead stay at reading contrast rather than
/// greying out, so the text can still be read while it is being heard.
class _Source extends StatelessWidget {
  const _Source({
    required this.chapter,
    required this.spoken,
    required this.tide,
    required this.scale,
  });

  final Chapter chapter;
  final ({int start, int end})? spoken;
  final Color tide;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle base = AppTextStyles.chapterSource(scale);
    final String text = chapter.chinese;

    if (spoken == null) {
      return Text(text, style: base.copyWith(color: colors.onSurface));
    }

    // Engines report ranges against the string handed to `speak`, but clamp
    // anyway: a stale range from the previous chapter must never throw.
    final int start = spoken!.start.clamp(0, text.length);
    final int end = spoken!.end.clamp(start, text.length);

    return Text.rich(
      TextSpan(
        children: <TextSpan>[
          TextSpan(
            text: text.substring(0, start),
            style: base.copyWith(color: colors.onSurface),
          ),
          TextSpan(
            text: text.substring(start, end),
            style: base.copyWith(color: tide),
          ),
          TextSpan(
            text: text.substring(end),
            style: base.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// The bar's controls at their two sizes.
///
/// Seven controls will not sit at tablet size across a phone without running
/// off the edge, so a narrow bar takes each of them a step down and pulls its
/// side padding in. [slot] is the width of the speed control, and of the gap
/// that balances it on the other side.
typedef _BarMetrics = ({double side, double slot, double button, double icon});

const _BarMetrics _roomy = (side: 16.0, slot: 56.0, button: 48.0, icon: 24.0);
const _BarMetrics _tight = (side: 8.0, slot: 40.0, button: 40.0, icon: 22.0);

/// Width below which the bar is drawn tight — every phone, and no tablet.
const double _tightBelow = 500;

/// Previous chapter, back five seconds, narration, forward five seconds, next
/// chapter — and the pace it is all read at.
class _PlayerBar extends StatelessWidget {
  const _PlayerBar({
    required this.isPlaying,
    required this.tide,
    required this.progress,
    required this.speed,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.canSkip,
    required this.onPrevious,
    required this.onTogglePlay,
    required this.onNext,
    required this.onSeek,
    required this.onSkipBack,
    required this.onSkipForward,
    required this.onSpeedChanged,
  });

  final bool isPlaying;

  /// The current chapter's place in the book. The one control that starts the
  /// narration is tinted by it, so the colour that will wash across the text
  /// is already on screen before you press it.
  final Color tide;

  /// How far through the recording playback has come, or null when a recording
  /// is not what is playing.
  final double? progress;

  /// The playback speed, always one of [AudioService.speeds].
  final double speed;

  final bool canGoPrevious;
  final bool canGoNext;

  /// Whether there is a recording to move five seconds along. False for a
  /// chapter the speech engine is reading: an utterance has no timeline.
  final bool canSkip;

  final VoidCallback onPrevious;
  final VoidCallback onTogglePlay;
  final VoidCallback onNext;

  /// Moves the recording to a fraction of its length. Completes once the
  /// player has been moved, which is what tells the progress line it can go
  /// back to following playback.
  final Future<void> Function(double fraction) onSeek;

  /// Move the recording five seconds either way from where it stands.
  final VoidCallback onSkipBack;
  final VoidCallback onSkipForward;

  final ValueChanged<double> onSpeedChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String action = isPlaying ? 'Stop' : 'Read aloud';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _ProgressLine(progress: progress, tide: tide, onSeek: onSeek),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final _BarMetrics bar = constraints.maxWidth < _tightBelow
                  ? _tight
                  : _roomy;

              return Padding(
                padding: EdgeInsets.fromLTRB(bar.side, 2, bar.side, 12),
                // Held to a hand's width so the controls stay together on a
                // tablet instead of drifting out to the far corners of the
                // screen.
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        // Balances the speed control opposite, so narration's
                        // own controls stay centred on the bar.
                        SizedBox(width: bar.slot),
                        _BarButton(
                          icon: Icons.arrow_back,
                          tooltip: 'Previous chapter',
                          onPressed: canGoPrevious ? onPrevious : null,
                          metrics: bar,
                        ),
                        _BarButton(
                          icon: Icons.replay_5,
                          tooltip: 'Back 5 seconds',
                          onPressed: canSkip ? onSkipBack : null,
                          metrics: bar,
                        ),
                        // The one control that can be asked to give ground.
                        // Below the width seven controls want, the caption
                        // fades away at its edge rather than the row striping
                        // itself yellow and black.
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              FilledButton(
                                onPressed: onTogglePlay,
                                style: FilledButton.styleFrom(
                                  backgroundColor: tide,
                                  foregroundColor:
                                      theme.brightness == Brightness.light
                                      ? AppColors.white
                                      : AppColors.paperDark,
                                  shape: const CircleBorder(),
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(54, 54),
                                  elevation: 0,
                                ),
                                child: Icon(
                                  isPlaying
                                      ? Icons.stop_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 26,
                                  semanticLabel: action,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                action,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.fade,
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 12,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _BarButton(
                          icon: Icons.forward_5,
                          tooltip: 'Forward 5 seconds',
                          onPressed: canSkip ? onSkipForward : null,
                          metrics: bar,
                        ),
                        _BarButton(
                          icon: Icons.arrow_forward,
                          tooltip: 'Next chapter',
                          onPressed: canGoNext ? onNext : null,
                          metrics: bar,
                        ),
                        SizedBox(
                          width: bar.slot,
                          child: _SpeedButton(
                            speed: speed,
                            onChanged: onSpeedChanged,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// One of the four buttons flanking the play control.
///
/// Drawn to the box [metrics] gives it rather than to whatever the theme would
/// choose: with seven controls sharing a phone's width there is no room left
/// over to be surprised by. The glyphs stay well apart even where the boxes
/// nearly touch, since each carries its own padding in to the icon.
class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.metrics,
  });

  final IconData icon;
  final String tooltip;

  /// Null where there is nothing for the button to act on, which greys it
  /// out: the chapter arrows at either end of the book, and the skip buttons
  /// wherever there is no recording running to move through.
  final VoidCallback? onPressed;

  final _BarMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        iconSize: metrics.icon,
        minimumSize: Size.square(metrics.button),
        maximumSize: Size.square(metrics.button),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

/// Height of the strip the progress line is drawn in. The line itself is a
/// hairline at the top of it; the rest is there for the finger, which needs
/// somewhere to land that a two-pixel rule cannot give it.
const double _progressStrip = 16;

/// A hairline of the chapter's wave colour, filling as the recording plays,
/// and the place to take hold of it.
///
/// It rides the bar's own top edge, so a chapter being spoken rather than
/// played — speech has no length to measure against — leaves nothing but the
/// border. Where there is a recording, dragging anywhere along the strip moves
/// playback to that point in the chapter, and a tap jumps straight to it.
///
/// While the finger is down the line follows it rather than the player: the
/// dragged position stands until the seek has gone through, so a last position
/// still in flight from the old point cannot pull the line backwards.
class _ProgressLine extends StatefulWidget {
  const _ProgressLine({
    required this.progress,
    required this.tide,
    required this.onSeek,
  });

  /// How far through the recording playback has come, or null when a recording
  /// is not what is playing — and so nothing to take hold of.
  final double? progress;

  final Color tide;
  final Future<void> Function(double fraction) onSeek;

  @override
  State<_ProgressLine> createState() => _ProgressLineState();
}

class _ProgressLineState extends State<_ProgressLine> {
  /// Where the finger is, as a fraction of the chapter, while it is down or
  /// its seek is still going through. Null when playback is left to itself.
  double? _held;

  bool get _seekable => widget.progress != null;

  /// The point under [globalPosition] as a fraction of the whole strip.
  double _fractionAt(Offset globalPosition) {
    final RenderBox box = context.findRenderObject()! as RenderBox;
    final double width = box.size.width;
    if (width <= 0) {
      return 0;
    }
    return (box.globalToLocal(globalPosition).dx / width).clamp(0.0, 1.0);
  }

  void _hold(Offset globalPosition) {
    setState(() => _held = _fractionAt(globalPosition));
  }

  /// Moves playback to where the finger let go, keeping the line there until
  /// the player has been moved.
  Future<void> _release() async {
    final double? at = _held;
    if (at == null) {
      return;
    }
    await widget.onSeek(at);
    if (mounted) {
      setState(() => _held = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final double? shown = _held ?? widget.progress;
    final bool holding = _held != null;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _seekable
          ? (TapDownDetails d) => _hold(d.globalPosition)
          : null,
      onTapUp: _seekable ? (TapUpDetails _) => _release() : null,
      onTapCancel: _seekable ? () => setState(() => _held = null) : null,
      onHorizontalDragStart: _seekable
          ? (DragStartDetails d) => _hold(d.globalPosition)
          : null,
      onHorizontalDragUpdate: _seekable
          ? (DragUpdateDetails d) => _hold(d.globalPosition)
          : null,
      onHorizontalDragEnd: _seekable ? (DragEndDetails _) => _release() : null,
      onHorizontalDragCancel: _seekable
          ? () => setState(() => _held = null)
          : null,
      child: SizedBox(
        height: _progressStrip,
        width: double.infinity,
        child: shown == null
            ? null
            : Semantics(
                slider: true,
                label: 'Playback position',
                value: '${(shown * 100).round()}%',
                child: Align(
                  alignment: Alignment.topCenter,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    curve: Curves.easeOut,
                    // Spans the bar: [Align] passes loose constraints down, so
                    // without this the line would shrink to the length played
                    // and sit in the middle of the screen.
                    width: double.infinity,
                    // Thickens under the finger: the only sign the line needs
                    // to give that it is the reader moving it and not the
                    // recording.
                    height: holding ? 4 : 2,
                    color: colors.outlineVariant,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: shown,
                      child: ColoredBox(color: widget.tide),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// The pace narration is read at.
///
/// A tap opens the five speeds rather than stepping through them: the reader
/// starts at half pace, and getting back to full should not take four taps.
class _SpeedButton extends StatelessWidget {
  const _SpeedButton({required this.speed, required this.onChanged});

  final double speed;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return PopupMenuButton<double>(
      initialValue: speed,
      onSelected: onChanged,
      tooltip: 'Playback speed',
      position: PopupMenuPosition.over,
      padding: EdgeInsets.zero,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<double>>[
        for (final double option in AudioService.speeds)
          PopupMenuItem<double>(
            value: option,
            height: 42,
            child: Text(
              _speedLabel(option),
              style: AppTextStyles.figure.copyWith(
                fontSize: 14,
                color: option == speed
                    ? colors.onSurface
                    : colors.onSurfaceVariant,
              ),
            ),
          ),
      ],
      child: SizedBox(
        height: 48,
        child: Center(
          child: Text(
            _speedLabel(speed),
            style: AppTextStyles.figure.copyWith(
              fontSize: 13,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// `0.5×`, `1×`, `1.25×`. A trailing `.0` would only make the label wider than
/// the speeds either side of it.
String _speedLabel(double speed) {
  final String value = speed == speed.roundToDouble()
      ? speed.toStringAsFixed(0)
      : '$speed';
  return '$value×';
}
