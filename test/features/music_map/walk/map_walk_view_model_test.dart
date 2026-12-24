import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_walk.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/features/music_map/music_map_provider.dart';
import 'package:music_player/features/music_map/walk/map_walk_view_model.dart';
import 'package:music_player/features/music_map/walk/walk_stops.dart';
import 'package:music_player/shared/song_lists/library_songs.dart';

const _walk = MapWalk([
  MapWalkStop(MapKind('Classical'), [1, 2]),
  MapWalkStop(MapKind('Pop'), [3]),
  MapWalkStop(MapKind('Classical'), [4]),
]);
const _other = MapWalk([
  MapWalkStop(MapKind('Electronic'), [5]),
  MapWalkStop(MapKind('Pop---Ballad'), [6]),
]);

LibrarySong _song(int id) => LibrarySong(
  id: id,
  mediaStoreId: id,
  title: 'Paper Lanterns $id',
  artist: 'The Examples',
  album: 'Made up',
  relativePath: 'Music/',
  durationMs: 200000,
  dateAddedSec: 0,
);

void main() {
  late ProviderContainer container;
  MusicMap? shownMap;
  MapWalkState state() => container.read(mapWalkProvider);
  MapWalkViewModel viewModel() => container.read(mapWalkProvider.notifier);

  void start(List<int> songIds, {MusicMap? map}) {
    shownMap = map;
    container = ProviderContainer.test(
      overrides: [
        musicMapProvider.overrideWith((ref) => shownMap),
        librarySongsByIdProvider.overrideWithValue(
          AsyncData({for (final id in songIds) id: _song(id)}),
        ),
      ],
    );
    container.listen(shownMapWalkProvider, (_, _) {});
  }

  test('undo brings back the walk that was cleared, once', () {
    start([]);
    viewModel()
      ..set(_walk)
      ..clear();
    expect((state().walk, state().cleared), (null, _walk));
    viewModel().undo();
    expect((state().walk, state().cleared), (_walk, null));
    viewModel().undo();
    expect(state().walk, _walk);
  });

  test('a new walk, and forget, leave nothing to undo', () {
    start([]);
    viewModel()
      ..set(_walk)
      ..clear()
      ..set(_other)
      ..undo();
    expect(state().walk, _other);
    viewModel()
      ..clear()
      ..forget()
      ..undo();
    expect((state().walk, state().cleared), (null, null));
  });

  test('songs that left the library are left out; without a stop between, no walk', () {
    start([1, 2, 3, 4]);
    viewModel().set(_walk);
    expect(container.read(shownMapWalkProvider), same(_walk));
    start([1, 3, 4]);
    viewModel().set(_walk);
    expect(container.read(shownMapWalkProvider)!.songIds, [1, 3, 4]);
    start([1, 2, 4]);
    viewModel().set(_walk);
    expect(container.read(shownMapWalkProvider), isNull);
  });

  test('a stop whose neighbourhood goes is left out, and comes back with it', () async {
    const classical = MapKind('Classical'), pop = MapKind('Pop'), jazz = MapKind('Jazz');
    const ballad = MapKind('Pop---Ballad');
    const walk = MapWalk([
      MapWalkStop(classical, [1]),
      MapWalkStop(ballad, [2]),
      MapWalkStop(jazz, [3]),
      MapWalkStop(classical, [4]),
    ]);
    MusicMap mapOf(Map<MapKind, List<int>> songIdsByKind) =>
        MusicMap(songIdsByKind: songIdsByKind, notYetSongIds: const [], mixSongIds: const []);
    Future<List<String>?> stopsOn(Map<MapKind, List<int>> songIdsByKind) async {
      shownMap = mapOf(songIdsByKind);
      container.invalidate(musicMapProvider);
      await container.pump();
      return container
          .read(shownMapWalkProvider)
          ?.stops
          .map((s) => '${s.kind.name} ${s.songIds}')
          .toList();
    }

    final all = {
      classical: [1, 4],
      ballad: [2],
      jazz: [3],
    };
    start([1, 2, 3, 4], map: mapOf(all));
    viewModel().set(walk);
    expect(container.read(shownMapWalkProvider), same(walk));
    expect(
      await stopsOn({
        classical: [1, 4],
        ballad: [2, 3],
      }),
      ['Classical [1]', 'Pop---Ballad [2]', 'Classical [4]'],
    );
    // The style is in the place of its genre now.
    expect(
      await stopsOn({
        classical: [1, 4],
        pop: [2],
        jazz: [3],
      }),
      ['Classical [1]', 'Pop [2]', 'Jazz [3]', 'Classical [4]'],
    );
    // The two equal stops touch and are one, which is no walk.
    expect(
      await stopsOn({
        classical: [1, 2, 3, 4],
      }),
      isNull,
    );
    await stopsOn(all);
    expect(container.read(shownMapWalkProvider), same(walk));
  });

  test('stops: not twice in a row, and equal stops that touch become one', () {
    const a = MapKind('Classical'), b = MapKind('Pop');
    expect(withStop([a], a), [a]);
    expect(withStop([a, b], a), [a, b, a]);
    expect(withoutStop([a, b, a, b], 1), [a, b]);
    expect(withoutStop([a, b, a], 2), [a, b]);
  });
}
