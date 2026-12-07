import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../data/lyrics/lyrics_settings.dart';
import '../../../core/theme/app_typography.dart';
import '../cover_swap.dart';
import '../now_playing_cover.dart';
import '../now_playing_gaps.dart';
import '../opening/opening_part.dart';
import '../snack_bar_place.dart';
import 'lyrics_pane.dart';
import 'lyrics_view_model.dart';

/// Now playing in lyrics mode (spec §4.10 "Lyrics mode"): the cover shrinks to 64 beside the
/// title, the tag chip and pill buttons hide, the Karaoke and Translation chips appear, and the
/// lyrics fill the middle; the seek bar, controls and quick actions stay.
///
/// The page passes in its own parts ([head], [titleRow], [seekBar], [controls],
/// [quickActions]) so both modes share them.
///
/// Landscape keeps the cover mode's two columns (review R3-A02: one column pushed every control
/// below the screen): the head, lyrics and quick actions on the left, where the cover was, and
/// the title, seek bar and controls on the right.
class LyricsModeLayout extends StatelessWidget {
  const LyricsModeLayout({
    super.key,
    required this.songId,
    required this.swap,
    required this.head,
    required this.titleRow,
    required this.seekBar,
    required this.controls,
    required this.quickActions,
    required this.landscapeLeftShare,
    this.onLyricsRect,
  });

  final int songId;
  final CoverSwap swap;
  final Widget head;
  final Widget titleRow;
  final Widget seekBar;
  final Widget controls;
  final Widget quickActions;

  /// Landscape: the left column's share of the width, the same as in cover mode, so the quick
  /// actions (and Lyrics, to close) stay where they were.
  final double landscapeLeftShare;

  /// Where the lyrics are on screen (Now playing floats its snackbars over them).
  final ValueChanged<Rect>? onLyricsRect;

  static void _ignore(Rect _) {}

  /// The lyrics never get less than this, even at 200% text (the page scrolls instead).
  static const double _minLyricsHeight = 240;

  /// Landscape: the lyrics' smallest height before the page scrolls (as the cover's there).
  static const double _landscapeMinLyricsHeight = 120;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      // Always scrollable so a drag down outside the lyrics reaches the page's close gesture.
      physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: IntrinsicHeight(
          child: constraints.maxWidth > constraints.maxHeight
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: _landscape(constraints),
                )
              : _portrait(),
        ),
      ),
    ),
  );

  /// `.player.lyrmode .np-content { column-gap: 14px }`.
  static const double _coverGap = 14;

  /// Design `.player.lyrmode` rows: 72 for the cover and title.
  static const double _titleRowHeight = 72;

  Widget _titleWithCover() => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: _titleRowHeight),
    child: Row(
      children: [
        Padding(
          padding: _SmallCover.padding,
          child: swap.cover(
            RectReporter(
              onRect: (rect) => swap.coverRect = rect,
              child: _SmallCover(songId: songId),
            ),
          ),
        ),
        const SizedBox(width: _coverGap),
        Expanded(child: titleRow),
      ],
    ),
  );

  Widget _toolChips() => OpeningPart(
    index: OpeningPart.title,
    child: swap.late(LyricsToolChips(songId: songId)),
  );

  Widget _lyrics({required double minHeight}) => Expanded(
    child: _IntrinsicFloor(
      minHeight: minHeight,
      child: RectReporter(
        onRect: onLyricsRect ?? _ignore,
        child: OpeningPart(
          index: OpeningPart.title,
          child: swap.late(LyricsPane(songId: songId)),
        ),
      ),
    ),
  );

  Widget _portrait() {
    // The lyrics pane itself runs to the screen's edges (`margin: 0 -16px`).
    Widget side(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: NowPlayingGaps.pageSide),
      child: child,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        side(head),
        side(_titleWithCover()),
        side(_toolChips()),
        _lyrics(minHeight: _minLyricsHeight),
        side(seekBar),
        const SizedBox(height: NowPlayingGaps.controls),
        side(controls),
        const SizedBox(height: NowPlayingGaps.quick),
        side(quickActions),
        const SizedBox(height: NowPlayingGaps.bottom),
      ],
    );
  }

  Widget _landscape(BoxConstraints constraints) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        width: (constraints.maxWidth - 2 * AppSpacing.xl) * landscapeLeftShare,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            head,
            _toolChips(),
            _lyrics(minHeight: _landscapeMinLyricsHeight),
            const SizedBox(height: AppSpacing.sm),
            quickActions,
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
      const SizedBox(width: AppSpacing.xl),
      // As in cover mode: the title at the top, the controls at the bottom.
      Expanded(
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.sm),
            _titleWithCover(),
            const Spacer(),
            seekBar,
            const SizedBox(height: NowPlayingGaps.landscapeControls),
            controls,
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    ],
  );
}

/// The cover at 64 dp, radius 12, beside the title in lyrics mode. It is drawn at about the big
/// cover's size and scaled down, so it is sharp while it flies and needs no new decoding.
class _SmallCover extends StatelessWidget {
  const _SmallCover({required this.songId});

  final int songId;

  static const double _size = 64;

  /// `.player.lyrmode .np-cover-wrap { padding: 4px 0 4px 4px }`.
  static const EdgeInsetsDirectional padding = EdgeInsetsDirectional.fromSTEB(
    AppSpacing.xs,
    AppSpacing.xs,
    0,
    AppSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final drawnSize =
        MediaQuery.sizeOf(context).shortestSide -
        2 * (NowPlayingGaps.pageSide + NowPlayingGaps.coverSide);
    return BigCoverPlace(
      radius: AppRadii.cover,
      drawnSize: drawnSize,
      child: SizedBox.square(
        dimension: _size,
        child: FittedBox(
          child: NowPlayingCover(
            songId: songId,
            size: drawnSize,
            radius: AppRadii.cover * drawnSize / _size,
          ),
        ),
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

  /// `.np-ltools { padding-top: 10px }`.
  static const double _topGap = 10;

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
      padding: const EdgeInsets.fromLTRB(AppSpacing.xs, _topGap, AppSpacing.xs, 2),
      child: Wrap(
        spacing: AppSpacing.sm,
        children: [
          if (hasKaraoke)
            FilterChip(
              label: Text(l10n.lyricsKaraoke),
              labelStyle: NowPlayingText.chipLabel,
              selected: settings.isKaraokeWordByWord,
              onSelected: controller.setKaraokeWordByWord,
            ),
          if (hasTranslation)
            FilterChip(
              label: Text(l10n.lyricsTranslation),
              labelStyle: NowPlayingText.chipLabel,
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
