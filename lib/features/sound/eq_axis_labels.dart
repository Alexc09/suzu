import 'dart:math' as math;

/// Which frequency numbers stand under the equalizer graph: all of them, or with large text only
/// every second or third, so that they never touch.
abstract final class EqAxisLabels {
  /// "1k" always shows; the others are counted from it.
  static const double anchorHz = 1000;

  /// The least space between two numbers.
  static const double leastGap = 4;

  /// The numbers to show, of those around [centers] with these [widths].
  static List<int> shown(List<double> centers, List<double> widths, {required int anchor}) {
    final from = math.max(0, anchor);
    for (var step = 1; step < centers.length; step++) {
      final picked = [for (var i = from % step; i < centers.length; i += step) i];
      if (_areApart(picked, centers, widths)) return picked;
    }
    return [if (centers.isNotEmpty) from];
  }

  static bool _areApart(List<int> picked, List<double> centers, List<double> widths) {
    for (var i = 1; i < picked.length; i++) {
      final (left, right) = (picked[i - 1], picked[i]);
      final gap = centers[right] - centers[left] - (widths[left] + widths[right]) / 2;
      if (gap < leastGap) return false;
    }
    return true;
  }
}
