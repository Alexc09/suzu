import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/car/car_library_snapshot.dart';
import 'package:music_player/app/car/car_library_sync.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/platform/fake_car_service.dart';

CarSnapshotInputs _inputs(String title) => CarSnapshotInputs(
  songs: [
    LibrarySong(
      id: 1,
      mediaStoreId: 101,
      title: title,
      artist: 'Mira Vale',
      album: '',
      relativePath: 'Music/',
      durationMs: 1000,
      dateAddedSec: 0,
    ),
  ],
  recentSongIds: const [],
  favouriteSongIds: const [],
  playlists: const [],
  smartPlaylists: const [],
  mixes: const [],
  isAiOn: true,
  playRule: const PlayTuning(),
  recentLimit: 50,
);

void main() {
  late FakeCarService car;
  late String title;
  late int readCount;
  late CarLibrarySync sync;

  setUp(() {
    car = FakeCarService();
    title = 'Paper Lanterns';
    readCount = 0;
    sync = CarLibrarySync(
      () async {
        readCount++;
        return _inputs(title);
      },
      car,
      const Duration(milliseconds: 20),
    );
  });
  tearDown(() => sync.dispose());

  Future<void> waitPastTheDelay() => Future<void>.delayed(const Duration(milliseconds: 300));

  test('many changes in a row send one snapshot after the delay', () async {
    sync
      ..markChanged()
      ..markChanged()
      ..markChanged();
    expect(car.sentSnapshots, isEmpty);

    await waitPastTheDelay();

    expect(readCount, 1);
    expect(car.sentSnapshots, hasLength(1));
    expect(car.sentSnapshots.single, contains('Paper Lanterns'));
  });

  test('an unchanged snapshot is not sent again; a changed one is', () async {
    await sync.sendNow();
    await sync.sendNow();
    expect(car.sentSnapshots, hasLength(1));

    title = 'Ember Road';
    await sync.sendNow();

    expect(car.sentSnapshots, hasLength(2));
    expect(car.sentSnapshots.last, contains('Ember Road'));
  });

  test('a failed send is reported and the next change sends again', () async {
    final errors = <Object>[];
    var isFailing = true;
    sync = CarLibrarySync(
      () async {
        if (isFailing) throw StateError('database closed');
        return _inputs(title);
      },
      car,
      const Duration(milliseconds: 20),
      onError: (error, _) => errors.add(error),
    );

    sync.markChanged();
    await waitPastTheDelay();
    isFailing = false;
    sync.markChanged();
    await waitPastTheDelay();

    expect(errors.single, isA<StateError>());
    expect(car.sentSnapshots, hasLength(1));
  });
}
