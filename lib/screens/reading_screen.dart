import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../services/audio_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Width at which the two languages stop being stacked and sit side by side.
const double _wideBreakpoint = 700;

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

  Chapter get _chapter => widget.chapters[_index];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _pager = PageController(initialPage: _index);
    _audio = AudioService()
      ..onStart = _onStart
      ..onProgress = _onProgress
      ..onComplete = _onComplete
      ..onError = _onError;
    _audioReady = _audio.init();
    _isPlaying = true;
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

  void _onComplete() {
    if (mounted) {
      setState(() {
        _isPlaying = false;
        _spoken = null;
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
      await _audio.stop();
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _spoken = null;
        });
      }
      return;
    }

    if (!_audio.supported) {
      _notice('This device cannot read the text aloud.');
      return;
    }

    // Make sure language, rate, and callbacks are set before speaking.
    await _audioReady;

    final bool hasVoice = await _audio.ensureChineseVoice();
    if (!mounted) {
      return;
    }
    if (!hasVoice) {
      _notice('No Chinese voice is installed. Add one in system settings.');
      return;
    }

    // Flip to "stop" straight away so a second tap interrupts the utterance
    // rather than starting a duplicate one during the engine's start delay.
    setState(() => _isPlaying = true);
    await _audio.speak(_chapter.chinese);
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
              canGoPrevious: _index > 0,
              canGoNext: _index < widget.chapters.length - 1,
              onPrevious: () => _goTo(_index - 1),
              onTogglePlay: _togglePlay,
              onNext: () => _goTo(_index + 1),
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
                      // The rule between the columns has to span whichever
                      // language runs longer, so the row is measured before it is
                      // laid out. One chapter's worth of text makes that cheap.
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

/// Previous chapter, narration, next chapter.
class _PlayerBar extends StatelessWidget {
  const _PlayerBar({
    required this.isPlaying,
    required this.tide,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onTogglePlay,
    required this.onNext,
  });

  final bool isPlaying;

  /// The current chapter's place in the book. The one control that starts the
  /// narration is tinted by it, so the colour that will wash across the text
  /// is already on screen before you press it.
  final Color tide;

  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onTogglePlay;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final String action = isPlaying ? 'Stop' : 'Read aloud';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      // Held to a hand's width so the controls stay together on a tablet
      // instead of drifting out to the far corners of the screen.
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              IconButton(
                onPressed: canGoPrevious ? onPrevious : null,
                tooltip: 'Previous chapter',
                icon: const Icon(Icons.arrow_back),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  FilledButton(
                    onPressed: onTogglePlay,
                    style: FilledButton.styleFrom(
                      backgroundColor: tide,
                      foregroundColor: theme.brightness == Brightness.light
                          ? AppColors.white
                          : AppColors.paperDark,
                      shape: const CircleBorder(),
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(54, 54),
                      elevation: 0,
                    ),
                    child: Icon(
                      isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                      size: 26,
                      semanticLabel: action,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    action,
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 12,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: canGoNext ? onNext : null,
                tooltip: 'Next chapter',
                icon: const Icon(Icons.arrow_forward),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
