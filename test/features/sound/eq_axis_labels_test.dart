import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/sound/eq_axis_labels.dart';

void main() {
  /// Ten numbers 26 apart, as on a narrow phone; the sixth is "1k".
  final centers = [for (var i = 0; i < 10; i++) 50.0 + 26 * i];
  List<int> shownAt(double width) =>
      EqAxisLabels.shown(centers, List.filled(centers.length, width), anchor: 5);

  test('all numbers show while there is space between them', () {
    expect(shownAt(18), [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
  });

  test('numbers that would touch leave out every second one, never "1k"', () {
    expect(shownAt(25), [1, 3, 5, 7, 9]);
  });

  test('still wider numbers leave out more, never "1k"', () {
    expect(shownAt(60), [2, 5, 8]);
    expect(shownAt(500), [5]);
  });
}
