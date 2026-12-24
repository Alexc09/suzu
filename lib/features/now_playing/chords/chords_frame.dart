import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../intrinsic_floor.dart';
import 'chords_note.dart';

/// Which of a style's layouts fits the place it has.
enum ChordsRoom {
  normal,

  /// A low phone (360 × 800 leaves about 300): tighter sizes.
  low,
  largeText,
  landscape,

  /// Landscape on a very low phone (780 × 360 leaves about 170), with normal text: the names of both
  /// chords must be in sight.
  lowestLandscape;

  /// The height of the chords view below which a phone is low.
  static const double _lowBelow = 350;

  /// The same in landscape, where every phone is low; nearly all of them are lower than this.
  static const double lowLandscapeBelow = 240;

  /// Lower than this in landscape, the usual sizes would push the next chord out of sight.
  static const double lowestLandscapeBelow = 216;

  bool get isSideways => this == landscape || this == lowestLandscape;

  static bool isLandscape(BuildContext context) =>
      MediaQuery.orientationOf(context) == Orientation.landscape;

  static ChordsRoom of(BuildContext context, double height, {double lowBelow = _lowBelow}) =>
      isLandscape(context)
      ? (height < lowestLandscapeBelow && !ChordsNote.isLargeText(context)
            ? lowestLandscape
            : landscape)
      : ChordsNote.isLargeText(context)
      ? largeText
      : height < lowBelow
      ? low
      : normal;
}

/// The page of Cards and Table: [band] (now and next), [area] with all the chords, the note. The area
/// takes the room that is left; what does not fit can be reached by scrolling. In landscape the band
/// stands at the left; with large text or little height, the note stays in sight below everything.
class ChordsFrame extends StatelessWidget {
  const ChordsFrame({
    super.key,
    required this.room,
    required this.minAreaHeight,
    required this.area,
    this.band,
  });

  final ChordsRoom room;
  final double minAreaHeight;

  /// Runs to the screen's edges.
  final Widget area;
  final Widget? band;

  static const double _gap = 8;
  static const double _tightGap = 6;
  static const double _landscapeBandWidth = 290;
  static const double _landscapeColumnGap = 20;

  @override
  Widget build(BuildContext context) {
    final isLandscape = room.isSideways;
    final gap = SizedBox(height: isLandscape || room == ChordsRoom.low ? _tightGap : _gap);
    const note = ChordsNote();
    if (!isLandscape) return _page(gap, note);
    return LayoutBuilder(
      builder: (context, constraints) =>
          ChordsNote.isLargeText(context) || constraints.maxHeight < ChordsRoom.lowLandscapeBelow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _page(gap, null)),
                gap,
                note,
              ],
            )
          : _page(gap, note),
    );
  }

  Widget _page(Widget gap, Widget? note) {
    final band = this.band;
    if (room.isSideways && band != null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(width: AppSpacing.xl),
          SizedBox(
            width: _landscapeBandWidth,
            child: ScrollIfNeeded(
              children: [
                Expanded(child: band),
                if (note != null) ...[gap, note],
              ],
            ),
          ),
          const SizedBox(width: _landscapeColumnGap),
          Expanded(child: area),
        ],
      );
    }
    return ScrollIfNeeded(
      children: [
        if (band != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
            child: band,
          ),
          gap,
        ],
        Expanded(
          child: IntrinsicFloor(minHeight: minAreaHeight, child: area),
        ),
        if (note != null) ...[gap, note],
      ],
    );
  }
}

/// A column as high as its place. One of [children] can be [Expanded]; what does not fit can be reached
/// by scrolling.
class ScrollIfNeeded extends StatelessWidget {
  const ScrollIfNeeded({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => NotificationListener<ScrollNotification>(
      // It scrolls on its own: a drag here never pulls Now playing down.
      onNotification: (_) => true,
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ),
    ),
  );
}
