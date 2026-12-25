import 'progression_finder.dart';
import 'progression_times.dart';

/// A place of a progression, by its index in [ProgressionMarks.placesOf].
typedef PlayingPlace = ({FoundProgression progression, int index});

/// Where a song plays each of its progressions, for the line that jumps there.
class ProgressionMarks {
  const ProgressionMarks(this._times, {required this.songLength});

  final ProgressionTimes _times;
  final Duration songLength;

  /// In order, and never beyond the end of the song.
  List<SongStretch> placesOf(FoundProgression progression) => [
    for (final (:start, :end) in progression.stretches)
      if (start < songLength) (start: start, end: end < songLength ? end : songLength),
  ];

  /// The place that the song plays at [position]. As under the seek bar ([ProgressionTimes]), a short
  /// break after a place still belongs to it. Null before the first place starts.
  PlayingPlace? playingAt(Duration position) {
    final progression = _times.at(position);
    if (progression == null) return null;
    final index = placesOf(progression).lastIndexWhere((place) => place.start <= position);
    return index < 0 ? null : (progression: progression, index: index);
  }
}

/// Neighbouring marks, by the index of the first and the last one.
typedef MarkGroup = ({int first, int last});

/// The marks of [places] on a line of [width], and which one a tap means. Lengths are in dp from the
/// start of the line.
class MarkGeometry {
  MarkGeometry(
    List<SongStretch> places, {
    required Duration songLength,
    required this.width,
    required double minMarkWidth,
  }) : marks = [
         for (final (:start, :end) in places)
           _markOf(
             width * (start.inMicroseconds / songLength.inMicroseconds),
             width * (end.inMicroseconds / songLength.inMicroseconds),
             width: width,
             minWidth: minMarkWidth,
           ),
       ];

  /// A short place still has a mark one can see, whole on the line.
  static ({double left, double right}) _markOf(
    double start,
    double end, {
    required double width,
    required double minWidth,
  }) {
    final left = start.clamp(0.0, width - minWidth);
    return (left: left, right: end < left + minWidth ? left + minWidth : end);
  }

  final double width;
  final List<({double left, double right})> marks;

  /// The mark nearest to [x]; where marks touch or overlap, the middle between them decides.
  int nearestTo(double x) {
    for (var index = 0; index < marks.length - 1; index++) {
      if (x < _middleAfter(index)) return index;
    }
    return marks.length - 1;
  }

  /// The part of the line whose taps mean the mark at [index]; at least the mark itself, so it is
  /// never empty.
  ({double left, double right}) areaOf(int index) {
    final mark = marks[index];
    final left = index == 0 ? 0.0 : _middleAfter(index - 1);
    final right = index == marks.length - 1 ? width : _middleAfter(index);
    return (
      left: left < mark.left ? left : mark.left,
      right: right > mark.right ? right : mark.right,
    );
  }

  /// The marks as buttons for a screen reader, in order. Up to [mostSingle] marks each is its own.
  /// Of more, those that lie on the first mark of a button belong to it: so many never fit side by
  /// side, and this leaves no more buttons than marks of the least width fit on the line.
  List<MarkGroup> groups({required int mostSingle}) {
    final joins = marks.length > mostSingle;
    final groups = <MarkGroup>[];
    var first = 0;
    for (var next = 1; next <= marks.length; next++) {
      if (joins && next < marks.length && marks[next].left < marks[first].right) continue;
      groups.add((first: first, last: next - 1));
      first = next;
    }
    return groups;
  }

  /// The part of the line of [group]: the areas of all its marks.
  ({double left, double right}) areaOfGroup(MarkGroup group) =>
      (left: areaOf(group.first).left, right: areaOf(group.last).right);

  double _middleAfter(int index) => (marks[index].right + marks[index + 1].left) / 2;
}
