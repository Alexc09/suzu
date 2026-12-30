/// Spacing, sizes and corner radii in dp (spec §1.4 and §1.5). The design uses a 4 dp grid.
library;

import 'package:flutter/widgets.dart';

abstract final class AppSpacing {
  /// Side padding for lists, cards and chips.
  static const double listSide = 16;

  /// Side padding for titles and text.
  static const double textSide = 20;

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

abstract final class AppSizes {
  static const double topBarHeight = 64;
  static const double topBarSidePadding = 4;

  /// Gap between the top bar's items: back, title, Stats, Settings, page actions (design `.topbar`
  /// and `.opage-bar` `gap: 4`).
  static const double topBarItemGap = 4;

  /// The bottom bar above the gesture area.
  static const double navBarHeight = 52;

  /// The action bar while selecting songs, above the gesture area.
  static const double selectionBarHeight = 72;

  /// Landscape: the navigation rail at the start side that replaces the bottom navigation.
  static const double navRailWidth = 112;
  static const double miniPlayerHeight = 64;
  static const double miniPlayerSideMargin = 10;
  static const double miniPlayerGapAboveNav = 8;

  static const double snackbarSideMargin = 12;

  /// Gap between a floating snackbar and the mini player (or bottom bar) under it.
  static const double snackbarGapAbove = 8;

  /// Round a floating snackbar near the bottom of the screen, its usual place.
  static const EdgeInsets snackbarMargin = EdgeInsets.fromLTRB(
    snackbarSideMargin,
    0,
    snackbarSideMargin,
    snackbarGapAbove,
  );

  /// Round a message over a sheet: at the sides 8 inside the sheet's edge, which is 8 from the screen's.
  /// Closer to it, a thin bright strip of the sheet shows round the message. Not higher than on a page,
  /// or it covers a button at the sheet's foot.
  static const EdgeInsets sheetMessageMargin = EdgeInsets.fromLTRB(16, 0, 16, snackbarGapAbove);

  /// The same on a page without bars, above the gesture area.
  static const double snackbarGapAboveGestureArea = 16;

  /// Extra space below the last row of a scroll view so it clears the mini player.
  static const double scrollEndGap = 28;

  static const double minTouchTarget = 48;
  static const double iconButton = 48;

  static const double songRowMinHeight = 72;
  static const double rowCover = 52;
  static const double smallCover = 44;
  static const double queueCover = 48;

  /// Small chips are 32 high and get an invisible 8 dp extension above and below.
  static const double chipHeight = 32;

  static const double pillButtonHeight = 48;
  static const double pillButtonSmallHeight = 40;

  /// Small buttons inside a red error card (design `.stg-err .pill-btn.sm`).
  static const double pillButtonErrorCardHeight = 44;

  /// Scroll distance after which the top bar turns `surfaceContainer`.
  static const double topBarTintAfterScroll = 4;

  /// Scroll distance after which the top bar title fades in.
  static const double topBarTitleAfterScroll = 44;

  static const double sheetMaxHeightFraction = 0.86;
}

abstract final class AppRadii {
  /// `--r-lg`: Now playing cover, carousel items.
  static const double large = 28;

  /// `--r-card`: cards, settings groups, mini player, tiles.
  static const double card = 16;

  /// Chord boxes: the table's beats and the strip's blocks.
  static const double chordBox = 14;

  /// Row covers (52), album card covers, menus, text fields.
  static const double cover = 12;

  /// Small covers (44), mini player cover.
  static const double smallCover = 10;

  /// Chips, tag chips.
  static const double chip = 8;

  /// Pill buttons, search field, nav indicator.
  static const double full = 999;

  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(card));
  static const BorderRadius chipRadius = BorderRadius.all(Radius.circular(chip));
  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(full));
}
