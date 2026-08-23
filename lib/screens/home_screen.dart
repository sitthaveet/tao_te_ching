import 'package:flutter/material.dart';

import '../models/chapter.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'reading_screen.dart';

/// The contents: all 81 chapters, in the book's two named halves.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// Loaded once and held for the life of the screen, so scrolling never
  /// touches the asset bundle.
  Future<List<Chapter>> _chapters = Chapter.loadAll();

  void _reload() {
    setState(() {
      _chapters = Chapter.loadAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          // A page rather than a screen: the measure stays readable however
          // wide the window gets.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder<List<Chapter>>(
              future: _chapters,
              builder:
                  (
                    BuildContext context,
                    AsyncSnapshot<List<Chapter>> snapshot,
                  ) {
                    if (snapshot.hasError) {
                      return _LoadFailed(
                        error: snapshot.error!,
                        onRetry: _reload,
                      );
                    }
                    if (!snapshot.hasData) {
                      return const SizedBox.shrink();
                    }
                    return _Contents(chapters: snapshot.data!);
                  },
            ),
          ),
        ),
      ),
    );
  }
}

class _Contents extends StatelessWidget {
  const _Contents({required this.chapters});

  final List<Chapter> chapters;

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      child: CustomScrollView(
        slivers: <Widget>[
          const SliverToBoxAdapter(child: _Masthead()),
          for (final Section section in Section.values) ...<Widget>[
            SliverPersistentHeader(
              pinned: true,
              delegate: _SectionHeader(section: section),
            ),
            _SectionChapters(
              chapters: chapters
                  .where((Chapter c) => c.section == section)
                  .toList(growable: false),
              all: chapters,
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: 48)),
        ],
      ),
    );
  }
}

/// The book's title. The three characters run top to bottom, the way a Chinese
/// book sets its title, and take their colour from the wave — 道 at its head,
/// 经 at its foot — so the masthead states the idea the rest of the app uses to
/// mark position.
class _Masthead extends StatelessWidget {
  const _Masthead();

  static const List<String> _title = <String>['道', '德', '经'];

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 34),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (int i = 0; i < _title.length; i++)
                Text(
                  _title[i],
                  style: AppTextStyles.mastheadChinese.copyWith(
                    color: AppColors.tide(
                      i / (_title.length - 1),
                      theme.brightness,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Tao Te Ching',
                  style: AppTextStyles.mastheadEnglish.copyWith(
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Eighty-one chapters, in Chinese and English',
                  style: AppTextStyles.caption.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pinned heading for one half of the book, so its name stays visible while
/// you scroll through its chapters.
class _SectionHeader extends SliverPersistentHeaderDelegate {
  const _SectionHeader({required this.section});

  final Section section;

  static const double _height = 46;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Container(
      height: _height,
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Text(
              section.chinese,
              style: AppTextStyles.sectionChinese.copyWith(
                color: AppColors.tide(
                  section == Section.tao ? 0 : 1,
                  theme.brightness,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              section.english.toUpperCase(),
              style: AppTextStyles.label.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(child: Divider(color: colors.outlineVariant)),
            const SizedBox(width: 14),
            Text(
              section.range,
              style: AppTextStyles.figure.copyWith(color: colors.outline),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_SectionHeader oldDelegate) =>
      oldDelegate.section != section;
}

class _SectionChapters extends StatelessWidget {
  const _SectionChapters({required this.chapters, required this.all});

  final List<Chapter> chapters;

  /// Every chapter, so opening one can page through the whole book rather than
  /// stopping at the end of its section.
  final List<Chapter> all;

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemCount: chapters.length,
      itemBuilder: (BuildContext context, int index) {
        final Chapter chapter = chapters[index];
        return _ChapterRow(
          chapter: chapter,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ReadingScreen(
                chapters: all,
                initialIndex: chapter.number - 1,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One line of the contents: the chapter's Chinese numeral and the words it
/// opens with, in both languages.
class _ChapterRow extends StatelessWidget {
  const _ChapterRow({required this.chapter, required this.onTap});

  final Chapter chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Chapters are cited by their numeral, so it leads the row —
                // right-aligned to keep a clean gutter against openings that
                // run from two characters to fifteen.
                SizedBox(
                  width: 62,
                  child: Text(
                    chineseNumeral(chapter.number),
                    textAlign: TextAlign.right,
                    style: AppTextStyles.tocNumeral.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        chapter.incipit,
                        style: AppTextStyles.tocIncipit.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        chapter.incipitEnglish,
                        // Openings run from four words to a dozen, so rows
                        // vary in height the way a book's contents do. The cap
                        // is only a guard against a third line.
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.tocGloss.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Divider(height: 1, color: colors.outlineVariant),
      ],
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'The chapters did not load.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: AppTextStyles.caption.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
