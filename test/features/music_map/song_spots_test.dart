import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/music_map/layout/song_spots.dart';
import 'package:music_player/features/music_map/layout/stable_random.dart';
import 'package:music_player/features/music_map/layout/town_tuning.dart';

const _tuning = SpotTuning();
const _label = Size(92, 24);
const _boxes = [
  Size(320, 480),
  Size(360, 640),
  Size(411, 800),
  Size(800, 360),
  // What is left of them between the sign and the bar, by the drawing's numbers.
  Size(292, 230),
  Size(332, 390),
  Size(383, 550),
  Size(772, 200),
];

HoodSpots _spots(int songs, Size box, {bool more = false, int seed = 1}) =>
    layoutSpots(songCount: songs, box: box, seed: seed, moreLabel: more ? _label : null);

double _gapBetween(SongSpot a, SongSpot b) =>
    (a.centre - b.centre).distance - (a.diameter + b.diameter) / 2;

/// The words under "and N more".
Rect _words(SongSpot more) => Rect.fromCenter(
  center: more.centre + Offset(0, more.diameter / 2 + _label.height / 2),
  width: _label.width,
  height: _label.height,
);

double _gapToWords(SongSpot spot, Rect words) {
  final nearest = Offset(
    spot.centre.dx.clamp(words.left, words.right),
    spot.centre.dy.clamp(words.top, words.bottom),
  );
  return (spot.centre - nearest).distance - spot.diameter / 2;
}

/// 40 made-up songs. The songs of a size group have the same plays, so one more play puts any of
/// them first in its group.
final _songs = [for (var i = 0; i < 40; i++) (id: 1000 + i * 7, plays: 200 - i ~/ 8 * 10)];

List<PlayedSong> _played(int id) => [
  for (final s in _songs) s.id == id ? (id: id, plays: s.plays + 1) : s,
];

void main() {
  for (final box in _boxes) {
    test('1 to 25 buttons never touch and stay in the oval of ${box.width} × ${box.height}', () {
      for (var count = 1; count <= 25; count++) {
        for (var seed = 0; seed < 9; seed++) {
          final more = count > 1 && seed.isEven;
          final spots = _spots(
            more ? count - 1 : count,
            box,
            more: more,
            seed: stableHash('$seed'),
          );
          final all = [...spots.songs, ?spots.more];
          expect(all, hasLength(count));
          for (final (i, a) in all.indexed) {
            for (final b in all.skip(i + 1)) {
              expect(_gapBetween(a, b), greaterThanOrEqualTo(_tuning.leastGap - 1e-6));
            }
            if (i < spots.songs.length && more) {
              expect(
                _gapToWords(a, _words(spots.more!)),
                greaterThanOrEqualTo(_tuning.leastGap - 1e-6),
                reason: '$count buttons',
              );
            }
            final r = a.diameter / 2;
            final reach = Offset(
              a.centre.dx / (spots.oval.halfWidth - r),
              a.centre.dy / (spots.oval.halfHeight - r),
            ).distance;
            expect(reach, lessThanOrEqualTo(1.0001), reason: '$count buttons');
            expect(
              (Offset.zero & box).expandToInclude(
                Rect.fromCircle(center: a.centre + box.center(Offset.zero), radius: r),
              ),
              Offset.zero & box,
            );
          }
          expect(spots.oval.halfWidth, lessThanOrEqualTo(box.width / 2));
          expect(spots.oval.halfHeight, lessThanOrEqualTo(box.height / 2));
        }
      }
    });
  }

  test('the same input gives the same spots, another seed gives others', () {
    final a = _spots(24, _boxes[1], more: true);
    final b = _spots(24, _boxes[1], more: true);
    expect(b.songs, a.songs);
    expect(b.more, a.more);
    expect(_spots(24, _boxes[1], more: true, seed: 2).songs, isNot(a.songs));
  });

  test('buttons for more played songs are bigger', () {
    final sizes = [for (final s in _spots(24, _boxes[2]).songs) s.diameter];
    expect(sizes, [...sizes]..sort((a, b) => b.compareTo(a)));
    expect(sizes.first, greaterThan(sizes.last));
  });

  test('every song keeps its spot after one more play', () {
    final before = arrangeSongs(_songs);
    expect(before.toSet(), hasLength(24));
    for (final id in before) {
      expect(arrangeSongs(_played(id)), before, reason: 'song $id');
    }
  });

  test('a song that joins a size group leaves the other groups alone', () {
    final songs = [..._songs];
    songs[8] = (id: songs[8].id, plays: 1000);
    final before = arrangeSongs(_songs);
    final after = arrangeSongs(songs);
    expect(after.take(8), contains(songs[8].id));
    expect(before.take(8), isNot(contains(songs[8].id)));
    expect(after.skip(16), before.skip(16));
  });

  test('the order the songs come in does not matter', () {
    expect(arrangeSongs(_songs.reversed.toList()), arrangeSongs(_songs));
  });

  test('songs with the same plays are picked by their hash, not by id', () {
    final songs = [for (var i = 0; i < 200; i++) (id: i, plays: 0)];
    final shown = arrangeSongs(songs);
    expect(shown.where((id) => id < 24).length, lessThan(12));
  });

  test('the song playing takes the last spot when it is not among the most played', () {
    final before = arrangeSongs(_songs);
    final rare = _songs.last.id;
    expect(before, isNot(contains(rare)));
    expect(arrangeSongs(_songs, playing: rare), [...before.take(23), rare]);
    expect(arrangeSongs(_songs, playing: before[3]), before);
    expect(arrangeSongs(_songs, playing: 999999), before);
  });

  test('a few songs, or none', () {
    expect(arrangeSongs(const []), isEmpty);
    expect(arrangeSongs(const [], playing: 4), isEmpty);
    expect(arrangeSongs(_songs.sublist(0, 3)).toSet(), {1000, 1007, 1014});
    expect(_spots(0, _boxes.first).songs, isEmpty);
  });

  group('a small box shows fewer songs', () {
    for (final box in _boxes) {
      test('at ${box.width} × ${box.height} every button is at least 48 dp', () {
        for (var seed = 0; seed < 5; seed++) {
          for (final count in [2, 9, 24, 25, 103]) {
            final fit = fitSpots(songCount: count, box: box, seed: seed, moreLabel: (_) => _label);
            final all = [...fit.spots.songs, ?fit.spots.more];
            expect(all.every((s) => s.diameter >= _tuning.leastDiameter), isTrue);
            expect(fit.spots.songs.length + fit.hidden, count);
            expect(fit.spots.more != null, fit.hidden > 0);
          }
        }
      });
    }

    test('and a big one all 24', () {
      final fit = fitSpots(
        songCount: 103,
        box: const Size(411, 800),
        seed: 1,
        moreLabel: (_) => _label,
      );
      expect(fit.spots.songs, hasLength(24));
      expect(fit.hidden, 79);
    });
  });

  test('an open neighbourhood fills only the spots of songs that are gone', () {
    final spots = arrangeSongs(_songs, count: 10);
    final gone = spots[3];
    final left = [
      for (final s in _songs)
        if (s.id != gone) (id: s.id, plays: s.id == spots[8] ? 999 : s.plays),
    ];
    final now = keepSpots(spots, left);
    expect(now, hasLength(10));
    expect(now.toSet(), hasLength(10));
    for (var i = 0; i < 10; i++) {
      expect(now[i], i == 3 ? isNot(gone) : spots[i]);
    }
    expect(keepSpots(spots, left, playing: _songs.last.id).last, _songs.last.id);
  });
}
