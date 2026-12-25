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

  test('Undo of a change: name and steps are back, and the songs follow', () async {
    container.listen(libraryProgressionsProvider, (_, _) {});
    final added = await own().add('Rainy day', steps('1* b7* b6* 5*'));
    await namesWhen((names) => names[ids[1]]?.contains(added.id) ?? false);
    final undo = await own().change(added, 'Sunday', steps('1* 2* 3* 4*'));
    await namesWhen((names) => names[ids[2]]!.contains(added.id));
    expect(await undo!(), isNull);
    final names = await namesWhen((names) => names[ids[1]]!.contains(added.id));
    expect(names[ids[2]], isEmpty);
    expect(await own().watchAll().first, [added]);
  });

  group('Undo of a change', () {
    final dark = steps('1* b7* b6* 5*');
    final light = steps('1* 2* 3* 4*');
    final third = steps('1 2 b3');
    Future<List<String>> all() async => [
      for (final own in await own().watchAll().first) '${own.name} ${own.numbers}',
    ];

    test('there is none when nothing changed', () async {
      final added = await own().add('Rainy day', dark);
      expect(await own().change(added, ' Rainy day ', dark), isNull);
      expect(await own().change(added, 'Rainy Day', dark), isNotNull);
    });

    test('a later change stays, and a deleted one stays deleted', () async {
      final added = await own().add('Rainy day', dark);
      final undo = (await own().change(added, 'Sunday', light))!;
      await own().change(added, 'Monday', light);
      expect(await undo(), isNull);
      expect(await all(), ['Monday 1-2-3-4']);
      final undoLater = (await own().change(added, 'Tuesday', light))!;
      await own().delete(added);
      expect(await undoLater(), isNull);
      expect(await all(), isEmpty);
    });

    test('another one has the old name by now: nothing changes', () async {
      final added = await own().add('Rainy day', dark);
      final undo = (await own().change(added, 'Sunday', light))!;
      final other = await own().add('rainy day', third);
      expect(await undo(), other);
      expect(await all(), ['rainy day 1-2-♭3', 'Sunday 1-2-3-4']);
    });

    test('another one has the old loop by now, from another start: nothing changes', () async {
      final added = await own().add('Rainy day', dark);
      final undo = (await own().change(added, 'Sunday', light))!;
      final other = await own().add('Evening', steps('b6* 5* 1* b7*'));
      expect(await undo(), other);
      expect(await all(), ['Evening ♭6-5-1-♭7', 'Sunday 1-2-3-4']);
    });

    test('a name that two had before the change comes back', () async {
      await own().add('Rainy day', third);
      final added = await own().add('Rainy day', dark);
      final undo = (await own().change(added, 'Sunday', dark))!;
      expect(await undo(), isNull);
      expect(await all(), ['Rainy day 1-♭7-♭6-5', 'Rainy day 1-2-♭3']);
    });
  });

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
