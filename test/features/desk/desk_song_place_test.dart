import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_song_place.dart';

const _length = Duration(seconds: 200);

DeskProgress _at(int seconds) => DeskProgress(Duration(seconds: seconds), _length);

void main() {
  late List<Duration> jumps;
  late DeskSongPlace place;
  DeskProgress shown() => place.progress.value;

  setUp(() {
    jumps = [];
    place = DeskSongPlace(jump: (position) async => jumps.add(position))..follow(1, _at(20));
  });

  testWidgets('a drag shows its place at once, and the player jumps only at the end', (_) async {
    place.beginDrag(0.25);
    expect(shown(), const DeskProgress(Duration(seconds: 50), _length, isHeld: true));
    place
      ..moveDrag(0.5)
      ..follow(1, _at(21));
    expect(shown().share, 0.5, reason: 'the song plays on below the finger');
    expect(jumps, isEmpty);
    place.endDrag();
    expect(jumps, const [Duration(seconds: 100)]);
    expect(shown(), _at(100));
    place.dispose();
  });

  testWidgets('the old place never comes back before the new one', (_) async {
    place.jumpTo(0.5);
    final places = <int>[];
    place.progress.addListener(() => places.add(shown().position.inSeconds));
    for (final seconds in [20, 21, 100, 101]) {
      place.follow(1, _at(seconds));
    }
    expect(places, [101]);
    place.dispose();
  });

  testWidgets('a player that does not jump is shown as it is after a while', (tester) async {
    place
      ..jumpTo(0.5)
      ..follow(1, _at(21));
    expect(shown(), _at(100));
    await tester.pump(DeskSongPlace.longestJump);
    expect(shown(), _at(21));
    place.dispose();
  });

  testWidgets('a jump that fails goes back', (tester) async {
    final broken = DeskSongPlace(jump: (_) async => throw StateError('no player'))
      ..follow(1, _at(20))
      ..jumpTo(0.5);
    await tester.pump();
    expect(broken.progress.value, _at(20));
    broken.dispose();
    place.dispose();
  });

  testWidgets('a jump to the end of a song that repeats shows its start', (_) async {
    place
      ..jumpTo(1)
      ..follow(1, _at(0));
    expect(shown(), _at(0));
    place.dispose();
  });

  testWidgets('another song under the finger ends the drag without a jump', (_) async {
    place
      ..beginDrag(0.5)
      ..follow(2, _at(0))
      ..moveDrag(0.6)
      ..endDrag();
    expect(shown(), _at(0));
    expect(jumps, isEmpty);
    place.dispose();
  });

  testWidgets('a jump is forgotten with its song', (_) async {
    place
      ..jumpTo(0.5)
      ..follow(2, _at(19));
    expect(shown(), _at(19));
    place.dispose();
  });

  testWidgets('without a length nothing moves, also when it goes in the middle of a drag', (
    _,
  ) async {
    const unknown = DeskProgress(Duration(seconds: 30), Duration.zero);
    place
      ..beginDrag(0.5)
      ..follow(1, unknown)
      ..endDrag();
    expect(shown(), unknown);
    place
      ..beginDrag(0.5)
      ..moveDrag(0.6)
      ..endDrag()
      ..jumpTo(0.5);
    expect(shown(), unknown);
    expect(jumps, isEmpty);
    place.dispose();
  });

  testWidgets('an emptied queue keeps the last song, which can no longer be moved', (_) async {
    place
      ..beginDrag(0.5)
      ..follow(null, DeskProgress.none)
      ..endDrag();
    expect(shown(), _at(20));
    expect(jumps, isEmpty);
    place.dispose();
  });

  testWidgets('a cancelled drag goes back, also after the page is gone', (_) async {
    place
      ..beginDrag(0.5)
      ..cancelDrag();
    expect(shown(), _at(20));
    place
      ..beginDrag(0.5)
      ..dispose()
      ..cancelDrag();
    expect(jumps, isEmpty);
  });
}
