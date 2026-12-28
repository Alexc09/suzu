import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Turns a place in a touch area into a share of the song.
abstract interface class DeskTrack {
  /// 0 at the start of the song and 1 at its end; less or more beyond them.
  double shareAt(Offset place, Size area);
}

/// A straight line, at first the whole width of the area.
class DeskLineTrack implements DeskTrack {
  const DeskLineTrack({this.start = Alignment.centerLeft, this.end = Alignment.centerRight});

  /// Where the song starts and ends in the area.
  final Alignment start;
  final Alignment end;

  @override
  double shareAt(Offset place, Size area) {
    final from = start.alongSize(area);
    final line = end.alongSize(area) - from;
    final way = place - from;
    return (way.dx * line.dx + way.dy * line.dy) / line.distanceSquared;
  }
}

/// A turn around [pivot], such as a record player's arm.
class DeskArcTrack implements DeskTrack {
  const DeskArcTrack({required this.pivot, required this.startAngle, required this.endAngle});

  /// In the area's own measures; it may lie outside the area.
  final Offset pivot;

  /// Where the song starts and ends, in radians: 0 points right, more turns clockwise. The end may
  /// be the smaller one.
  final double startAngle;
  final double endAngle;

  @override
  double shareAt(Offset place, Size area) {
    final middle = (startAngle + endAngle) / 2;
    // From the middle of the arc, so that the angle wraps around on the far side of the pivot.
    final turn = (place - pivot).direction - middle;
    final nearest = turn - 2 * math.pi * (turn / (2 * math.pi)).roundToDouble();
    return 0.5 + nearest / (endAngle - startAngle);
  }
}

/// A line whose first and last mark lie [inset] inside the area's sides, such as a radio's scale.
class DeskInsetLineTrack implements DeskTrack {
  const DeskInsetLineTrack({required this.inset});

  final double inset;

  @override
  double shareAt(Offset place, Size area) => (place.dx - inset) / (area.width - 2 * inset);
}

/// A knob that is turned by a drag to the right or up; [travel] is the way for the whole song. For
/// an area that is grabbed: only the way counts, not where it began.
class DeskKnobTrack implements DeskTrack {
  const DeskKnobTrack({required this.travel});

  final double travel;

  @override
  double shareAt(Offset place, Size area) => (place.dx - place.dy) / travel;
}
