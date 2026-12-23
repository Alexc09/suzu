import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/models.dart';

import '../test_kit.dart';
import 'library_progressions_kit.dart';
import 'own_progression_test.dart' show steps;
import 'progression_test_kit.dart';

class _FastSetting extends ChordsSettingsController {
  @override
  ChordsSettings build() => const ChordsSettings();
}

void main() {
  late AppDatabase db;
  late List<int> ids;
  late ProviderContainer container;
  OwnProgressionsRepository own() => container.read(ownProgressionsRepositoryProvider);

  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [for (var i = 1; i <= 3; i++) scannedSong(i)]);
    await seedChords(db, ids[0], times(12, 'C G Am F'));
    await seedChords(db, ids[1], times(12, 'C B♭ A♭ G'));
    await seedChords(db, ids[2], times(12, 'C Dm Em F'));
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        knownProgressionsProvider.overrideWithValue(realKnownProgressions),
        clockProvider.overrideWithValue(() => DateTime(2026)),
        chordsSettingsProvider.overrideWith(_FastSetting.new),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<Map<int, Set<String>>> namesWhen(
    bool Function(Map<int, Set<String>> names) isRight,
  ) async {
    for (var i = 0; i < 200; i++) {
      final now = container.read(libraryProgressionsProvider).value;
      if (now != null && now.waitingSongIds.isEmpty && isRight(now.namesBySongId)) {
        return now.namesBySongId;
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    fail('${container.read(libraryProgressionsProvider)}');
  }

  test(
    'songs follow by themselves when an own one is added, changed, deleted and put back',
    () async {
      container.listen(libraryProgressionsProvider, (_, _) {});
      await namesWhen((names) => names[ids[0]]?.contains('axis') ?? false);

      final added = await own().add(' Rainy day ', steps('1* b7* b6* 5*'));
      expect(added.name, 'Rainy day');
      final id = added.id;
      var names = await namesWhen((names) => names[ids[1]]!.contains(id));
      expect(names[ids[0]], {'axis'});
      expect(names[ids[2]], isEmpty);

      await own().change(added, 'Rainy day', steps('1* 2* 3* 4*'));
      names = await namesWhen((names) => names[ids[2]]!.contains(id));
      expect(names[ids[1]], isEmpty);

      final changed = container.read(ownProgressionsProvider).value!.single;
      await own().delete(changed);
      await namesWhen((names) => names[ids[2]]!.isEmpty);
      expect(container.read(libraryProgressionsProvider).value!.isDeleted(id), isTrue);

      await own().putBack(changed);
      await namesWhen((names) => names[ids[2]]!.contains(id));
      expect(container.read(libraryProgressionsProvider).value!.isDeleted(id), isFalse);
      expect(container.read(ownProgressionsProvider).value, [changed]);
    },
  );

  test('until the songs are worked out again, they keep the names they had', () async {
    final repository = container.read(libraryProgressionsRepositoryProvider);
    Future<LibraryProgressions> now() => repository.load(ChordModel.fast);
    await repository.bringUpToDate();
    final added = await own().add('Rainy day', steps('1* b7* b6* 5*'));
    var library = await now();
    expect(library.waitingSongIds, ids.toSet());
    expect(library.songsWithChordsCount, 3);
    expect(library.songCountsByName, {'axis': 1});
    expect(library.isCounted('axis'), isTrue);
    expect(library.isCounted(added.id), isFalse, reason: 'nobody knows its songs yet');

    await repository.bringUpToDate();
    expect((await now()).songCountsByName, {'axis': 1, added.id: 1});
    await own().change(added, 'Rainy day', steps('1* 2* 3* 4*'));
    library = await now();
    expect(library.songCountsByName, {'axis': 1, added.id: 1});

    await own().delete(added);
    library = await now();
    expect(library.waitingSongIds, ids.toSet());
    expect(library.songCountsByName, {'axis': 1}, reason: 'a deleted one has no songs');
  });

  test('a new name works no song out again', () async {
    final added = await own().add('Rainy day', steps('1* b7* b6* 5*'));
    final repository = container.read(libraryProgressionsRepositoryProvider);
    await repository.bringUpToDate();
    await own().change(added, 'Sunday', added.steps);
    expect((await repository.load(ChordModel.fast)).waitingSongIds, isEmpty);
  });

  test(
    'two made at the same moment have their own ids, the newest first; a name is needed',
    () async {
      final first = await own().add('One', steps('1 2 3'));
      final second = await own().add('Two', steps('1 2 4'));
      expect(first.id, isNot(second.id));
      expect((await own().watchAll().first).map((own) => own.name), ['Two', 'One']);
      await expectLater(own().add('  ', steps('1 2 3')), throwsArgumentError);
    },
  );

  test('how many songs repeat a loop that is not saved yet', () async {
    final repository = container.read(libraryProgressionsRepositoryProvider);
    final typed = steps('b6* 5* 1* b7*');
    expect(await repository.countSongsWith(typed, ChordModel.fast), 1);
    expect(await repository.countSongsWith(steps('1 2 b3'), ChordModel.fast), 0);
    final saved = await own().add('Rainy day', typed);
    expect(await repository.countSongsWith(typed, ChordModel.fast, replacesId: saved.id), 1);
    expect(
      await repository.countSongsWith(typed, ChordModel.fast, isCancelled: () => true),
      isNull,
    );
  });
}
