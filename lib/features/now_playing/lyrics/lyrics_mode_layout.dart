import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/song_cover.dart';
import '../../../data/lyrics/lyrics_settings.dart';
import '../now_playing_view_model.dart';
import '../snack_bar_place.dart';
import 'lyrics_pane.dart';
import 'lyrics_view_model.dart';

/// Now playing in lyrics mode (spec §4.10 "Lyrics mode"): the cover shrinks to 64 beside the
/// title, the tag chip and pill buttons hide, the Karaoke and Translation chips appear, and the
/// lyrics fill the middle; the seek bar, controls and quick actions stay.
///
/// The page passes in its own parts ([head], [titleRow], [seekBar], [controls],
/// [quickActions]) so both modes share them.
class LyricsModeLayout extends StatelessWidget {
  const LyricsModeLayout({
    super.key,
    required this.songId,
    required this.head,
    required this.titleRow,
    required this.seekBar,
    required this.controls,
    required this.quickActions,
    this.onLyricsRect,
  });

  final int songId;
  final Widget head;
  final Widget titleRow;
  final Widget seekBar;
  final Widget controls;
  final Widget quickActions;

  /// Where the lyrics are on screen (Now playing floats its snackbars over them).
  final ValueChanged<Rect>? onLyricsRect;

  static void _ignore(Rect _) {}

  /// The lyrics never get less than this, even at 200% text (the page scrolls instead).
  static const double _minLyricsHeight = 240;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      // Always scrollable so a drag down outside the lyrics reaches the page's close gesture.
      physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: IntrinsicHeight(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                head,
                Row(
                  children: [
                    _SmallCover(songId: songId),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: titleRow),
                  ],
                ),
                LyricsToolChips(songId: songId),
                Expanded(
                  child: _IntrinsicFloor(
                    minHeight: _minLyricsHeight,
                    child: RectReporter(
                      onRect: onLyricsRect ?? _ignore,
                      child: LyricsPane(songId: songId),
                    ),
                  ),
                ),
                seekBar,
                const SizedBox(height: AppSpacing.sm),
                controls,
                const SizedBox(height: AppSpacing.sm),
                quickActions,
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The cover at 64 dp, radius 12, beside the title in lyrics mode.
class _SmallCover extends ConsumerWidget {
  const _SmallCover({required this.songId});

  final int songId;

  static const double _size = 64;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(nowPlayingSongProvider(songId)).value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: SongCover(
        art: CoverArt(
          seedKey: '$songId',
          title: details?.song.title ?? '',
          artworkBytes: details?.artwork,
        ),
        size: _size,
        radius: AppRadii.cover,
      ),
    );
  }
}

/// The Karaoke and Translation chips above the lyrics (design `.np-ltools`). They switch the
/// same settings as Settings › Lyrics. Karaoke shows only for lyrics with word timing,
/// Translation only for lyrics with a translation; no chips without lyrics.
class LyricsToolChips extends ConsumerWidget {
  const LyricsToolChips({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final view = ref.watch(lyricsViewProvider(songId)).value;
    if (view is! LyricsShown) return const SizedBox.shrink();
    final settings = ref.watch(lyricsSettingsProvider);
    final controller = ref.read(lyricsSettingsProvider.notifier);
    final hasKaraoke = view.lyrics.hasWordTiming;
    final hasTranslation = view.lyrics.hasTranslation;
    if (!hasKaraoke && !hasTranslation) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xs, 10, AppSpacing.xs, 2),
      child: Wrap(
        spacing: AppSpacing.sm,
        children: [
          if (hasKaraoke)
            FilterChip(
              label: Text(l10n.lyricsKaraoke),
              selected: settings.isKaraokeWordByWord,
              onSelected: controller.setKaraokeWordByWord,
            ),
          if (hasTranslation)
            FilterChip(
              label: Text(l10n.lyricsTranslation),
              selected: settings.showsTranslation,
              onSelected: controller.setShowTranslation,
            ),
        ],
      ),
    );
  }
}

/// Reports [minHeight] as its child's intrinsic height, so [IntrinsicHeight] can size the page
/// without asking the scrolling lyrics (which can't answer).
class _IntrinsicFloor extends SingleChildRenderObjectWidget {
  const _IntrinsicFloor({required this.minHeight, super.child});

  final double minHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderIntrinsicFloor(minHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderIntrinsicFloor renderObject) =>
      renderObject.minHeight = minHeight;
}

class _RenderIntrinsicFloor extends RenderProxyBox {
  _RenderIntrinsicFloor(this._minHeight);

  double _minHeight;

  set minHeight(double value) {
    if (value == _minHeight) return;
    _minHeight = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _minHeight;

  @override
  double computeMaxIntrinsicHeight(double width) => _minHeight;

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;
}
