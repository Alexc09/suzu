import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/player_bar/heard_trail.dart';

void main() {
  HeardTrail heard(List<int> songIds) {
    final trail = HeardTrail();
    songIds.forEach(trail.onPlaying);
    return trail;
  }

  test('nothing was heard before the first song', () {
    expect(heard([]).before, isNull);
    expect(heard([1, 1]).before, isNull);
  });

  test('going back leads further back each time', () {
    final trail = heard([1, 2, 2, 3]);
    expect(trail.before, 2);
    trail.onPlaying(2);
    expect(trail.before, 1);
    trail.onPlaying(1);
    expect(trail.before, isNull);
    trail.onPlaying(3);
    expect(trail.before, 1);
  });

  test('it keeps the last 100 songs', () {
    final trail = heard([for (var id = 0; id <= 150; id++) id]);
    for (var id = 149; id >= 50; id--) {
      expect(trail.before, id);
      trail.onPlaying(id);
    }
    expect(trail.before, isNull);
  });
}
