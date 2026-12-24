import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../cover_swap.dart';
import '../intrinsic_floor.dart';
import '../now_playing_controls.dart';
import '../now_playing_head.dart';
import '../opening/opening_part.dart';
import '../pane_mode_cover.dart';
import '../snack_bar_place.dart';

/// Now playing with the chords in landscape (tonal-chords.css `.ch-land`): one slim line at the top,
/// the chords, one slim line of controls. No bottom buttons: Back or the menu leaves the chords.
class ChordsLandscapeLayout extends StatelessWidget {
  const ChordsLandscapeLayout({
    super.key,
    required this.songId,
    required this.swap,
    required this.tools,
    required this.pane,
    required this.menuButton,
    required this.titleRow,
    required this.seekBar,
    required this.controls,
    required this.onPaneRect,
  });

  final int songId;
  final CoverSwap swap;
  final Widget tools;
  final Widget pane;
  final Widget menuButton;
  final Widget titleRow;
  final Widget seekBar;
  final Widget controls;

  /// Where [pane] is on screen (Now playing floats its snackbars over it).
  final ValueChanged<Rect> onPaneRect;

  static const double _coverSize = 40;
  static const double _topGap = 12;
  static const double _rowGap = 6;
  static const double _seekGap = 24;
  static const double _bottomGap = 14;

  /// With large text the chips get no more than this share of the width, and scroll sideways.
  static const double _toolsMostShare = 0.45;

  /// Lower than this the page scrolls. A phone 360 high just has it between its bars.
  static const double _minPaneHeight = 170;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      // Always scrollable so a drag down outside the view reaches the page's close gesture.
      physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: IntrinsicHeight(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _side(_top(constraints.maxWidth * _toolsMostShare)),
              const SizedBox(height: _rowGap),
              Expanded(
                child: IntrinsicFloor(
                  minHeight: _minPaneHeight,
                  child: RectReporter(
                    onRect: onPaneRect,
                    child: OpeningPart(index: OpeningPart.title, child: swap.latePane(pane)),
                  ),
                ),
              ),
              const SizedBox(height: _rowGap),
              _side(
                Row(
                  children: [
                    SizedBox(width: NowPlayingControlsSize.slimWidth, child: controls),
                    const SizedBox(width: _seekGap),
                    Expanded(child: seekBar),
                  ],
                ),
              ),
              const SizedBox(height: _bottomGap),
            ],
          ),
        ),
      ),
    ),
  );

  static Widget _side(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
    child: child,
  );

  Widget _top(double toolsMaxWidth) => Row(
    spacing: _topGap,
    children: [
      const OpeningPart(index: OpeningPart.head, child: NowPlayingCloseButton()),
      PaneModeCover(songId: songId, swap: swap, size: _coverSize, radius: AppRadii.smallCover),
      Expanded(child: titleRow),
      ConstrainedBox(
        constraints: BoxConstraints(maxWidth: toolsMaxWidth),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: OpeningPart(index: OpeningPart.title, child: swap.latePane(tools)),
        ),
      ),
      OpeningPart(index: OpeningPart.head, child: menuButton),
    ],
  );
}
