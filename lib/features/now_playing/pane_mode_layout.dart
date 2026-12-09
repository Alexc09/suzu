import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_dimensions.dart';
import 'cover_swap.dart';
import 'now_playing_cover.dart';
import 'now_playing_gaps.dart';
import 'opening/opening_part.dart';
import 'snack_bar_place.dart';

/// Now playing with the lyrics (spec §4.10 "Lyrics mode") or the chords: the cover shrinks to 64
/// beside the title, the tag chip and pill buttons hide, the view's own chips ([tools]) appear, and
/// the view ([pane]) fills the middle; the seek bar, controls and quick actions stay.
///
/// The page passes in its own parts ([head], [titleRow], [seekBar], [controls],
/// [quickActions]) so both modes share them.
///
/// Landscape keeps the cover mode's two columns (review R3-A02: one column pushed every control
/// below the screen): the head, the view and quick actions on the left, where the cover was, and
/// the title, seek bar and controls on the right.
class PaneModeLayout extends StatelessWidget {
  const PaneModeLayout({
    super.key,
    required this.songId,
    required this.swap,
    required this.tools,
    required this.pane,
    required this.head,
    required this.titleRow,
    required this.seekBar,
    required this.controls,
    required this.quickActions,
    required this.landscapeLeftShare,
    this.onPaneRect,
  });

  final int songId;
  final CoverSwap swap;
  final Widget tools;
  final Widget pane;
  final Widget head;
  final Widget titleRow;
  final Widget seekBar;
  final Widget controls;
  final Widget quickActions;

  /// Landscape: the left column's share of the width, the same as in cover mode, so the quick
  /// actions (and Lyrics or Chords, to close) stay where they were.
  final double landscapeLeftShare;

  /// Where [pane] is on screen (Now playing floats its snackbars over it).
  final ValueChanged<Rect>? onPaneRect;

  static void _ignore(Rect _) {}

  /// The view never gets less than this, even at 200% text (the page scrolls instead).
  static const double _minPaneHeight = 240;

  /// Landscape: the view's smallest height before the page scrolls (as the cover's there).
  static const double _landscapeMinPaneHeight = 120;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      // Always scrollable so a drag down outside the view reaches the page's close gesture.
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

  Widget _toolChips() => OpeningPart(index: OpeningPart.title, child: swap.latePane(tools));

  Widget _pane({required double minHeight}) => Expanded(
    child: _IntrinsicFloor(
      minHeight: minHeight,
      child: RectReporter(
        onRect: onPaneRect ?? _ignore,
        child: OpeningPart(index: OpeningPart.title, child: swap.latePane(pane)),
      ),
    ),
  );

  Widget _portrait() {
    // The view itself runs to the screen's edges (`margin: 0 -16px`).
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
        _pane(minHeight: _minPaneHeight),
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
            _pane(minHeight: _landscapeMinPaneHeight),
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

/// The cover at 64 dp, radius 12, beside the title. It is drawn at about the big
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

/// Reports [minHeight] as its child's intrinsic height, so [IntrinsicHeight] can size the page
/// without asking a scrolling view (which can't answer).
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
