import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart'
    show ApplyInterceptor, DatabaseConnection, QueryExecutor, QueryInterceptor;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/play_history_repository.dart';
import 'package:music_player/features/mixes/mix_wording.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';

import '../../data/test_kit.dart';

/// Three made-up groups of 6 songs that sound alike within a group:
/// - calm Korean K-pop (1 of them instrumental),
/// - energetic Japanese songs, 4 of them Trance,
/// - energetic songs with no style or language guesses.
const _calmTitles = [
  'Paper Lanterns - Live',
  'Quiet Harbour (Acoustic)',
  'Glass River',
  'Night Market',
  'Slow Tide',
  'Moon Pool',
];
const _tranceTitles = [
  'Neon Steps',
  'Bright Signal',
  'Fast Lane',
  'Laser Garden',
  'Pulse Line',
  'Star Run',
];
const _plainTitles = ['Dust Road', 'Iron Gate', 'Red Brick', 'Tin Roof', 'Clay Hill', 'Oak Door'];

typedef _Library = ({AppDatabase db, List<int> calm, List<int> trance, List<int> plain});

Future<_Library> _seedLibrary({bool withUnanalysedSong = false, AppDatabase? into}) async {
  final db = into ?? inMemoryDatabase();
  final titles = [..._calmTitles, ..._tranceTitles, ..._plainTitles];
  final ids = await seedSongs(db, [
    for (var i = 0; i < titles.length; i++) scannedSong(i + 1, title: titles[i]),
    if (withUnanalysedSong) scannedSong(99, title: 'Not Analysed Yet'),
  ]);
  final random = Random(3);
  for (var i = 0; i < titles.length; i++) {
    final group = i ~/ 6;
    final isCalm = group == 0;
    await seedAnalysis(
      db,
      ids[i],
      embedding: axisEmbedding(group, random, noise: 0.4),
      styles: switch (group) {
        0 => const [('Pop---K-pop', 0.6)],
        1 when i % 6 < 4 => const [('Electronic---Trance', 0.6)],
        _ => const [],
      },
      hasVocals: !(isCalm && i == 5),
      languageCode: switch (group) {
        0 => 'ko',
        1 => 'ja',
        _ => null,
      },
      languageProbability: group == 2 ? null : 0.9,
      danceability: isCalm ? 0.1 : 0.9,
      moodHappy: isCalm ? 0.1 : 0.8,
      moodRelaxed: isCalm ? 0.9 : 0.1,
      moodAggressive: isCalm ? 0 : 0.5,
    );
  }
  return (db: db, calm: ids.sublist(0, 6), trance: ids.sublist(6, 12), plain: ids.sublist(12, 18));
}

/// Counts the reads of song labels that go through the test's own isolate.
class _LabelReads extends QueryInterceptor {
  int count = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    if (statement.contains('language_probability')) count++;
    return super.runSelect(executor, statement, args);
  }
}

ProviderContainer _container(AppDatabase db, {Tuning tuning = _tuning}) {
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(FixedClock(DateTime(2026, 3, 1, 15)).asClock),
      tuningProvider.overrideWithValue(tuning),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

const _tuning = Tuning(mixes: MixTuning(mixCount: 3, homeMixCount: 1));

extension on ProviderContainer {
  /// Reads an auto-dispose provider while keeping it alive until the test ends.
  Future<T> kept<T>(ProviderListenable<Future<T>> provider) {
    final subscription = listen(provider, (_, _) {});
    addTearDown(subscription.close);
    return subscription.read();
  }

  Future<MixesState> mixes() => kept(mixesViewModelProvider.future);
}

MixView _mixWith(MixesState state, int songId) =>
    [...state.onHome, ...state.others].singleWhere((m) => m.songIds.contains(songId));

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('MixesViewModel', () {
    late _Library library;

    setUp(() async {
      library = await _seedLibrary();
      addTearDown(library.db.close);
    });

    test('splits the mixes into On Home and the others, by homeMixCount', () async {
      final state = await _container(library.db).mixes();
      expect(state.isEmpty, isFalse);
      expect(state.groupedSongCount, 18);
      expect(state.onHome, hasLength(1));
      expect(state.others, hasLength(2));
      expect(state.onHome.single.isOnHome, isTrue);
      expect(state.others.every((m) => !m.isOnHome), isTrue);
      // Every group became one mix with all of its songs.
      for (final group in [library.calm, library.trance, library.plain]) {
        expect(_mixWith(state, group.first).songIds.toSet(), group.toSet());
      }
      expect(state.mix(state.others.last.mixIndex), same(state.others.last));
      expect(state.mix(-1), isNull);
    });

    test(
      'mixes with fewer than minSongs songs are left out, and their songs not counted',
      () async {
        final extra = await seedSongs(library.db, [
          scannedSong(50, title: 'Lone Bell'),
          scannedSong(51, title: 'Lone Drum'),
        ]);
        final random = Random(4);
        for (final id in extra) {
          await seedAnalysis(library.db, id, embedding: axisEmbedding(3, random, noise: 0.1));
        }
        Future<MixesState> withMinSongs(int minSongs) => _container(
          library.db,
          tuning: Tuning(mixes: MixTuning(mixCount: 4, minSongs: minSongs)),
        ).mixes();

        final every = await withMinSongs(2);
        expect(every.all, hasLength(4));
        expect(every.groupedSongCount, 20);
        final state = await withMinSongs(3);
        expect(state.all, hasLength(3));
        expect(state.all.expand((mix) => mix.songIds), isNot(contains(extra.first)));
        expect(state.groupedSongCount, 18);
        expect((await withMinSongs(7)).isEmpty, isTrue);
      },
    );

    test('names come from the example titles, shortened, two per mix', () async {
      final state = await _container(library.db).mixes();
      final calm = _mixWith(state, library.calm.first);
      expect(calm.exampleSongs, hasLength(3));
      expect(calm.names, hasLength(2));
      final shortCalmNames = ['Paper Lanterns', 'Quiet Harbour', ..._calmTitles.sublist(2)];
      for (final name in calm.names) {
        expect(shortCalmNames, contains(name));
      }
      // The names are the examples' titles in example order.
      final exampleTitles = [for (final song in calm.exampleSongs) song.title];
      expect(calm.names.first, exampleTitles.first.split(RegExp(r' - | \(')).first);
    });

    test('mood, singing count and guesses per mix', () async {
      final state = await _container(library.db).mixes();
      final calm = _mixWith(state, library.calm.first);
      expect(calm.mood, MixMood.calm);
      expect(calm.singingCount, 5);
      expect(calm.styleGuesses, const [MixGuess(LabelKind.style, 'Pop---K-pop', 6)]);
      expect(calm.languageGuesses, const [MixGuess(LabelKind.language, 'ko', 5)]);

      final trance = _mixWith(state, library.trance.first);
      expect(trance.mood, MixMood.energetic);
      expect(trance.singingCount, 6);
      // Trance covers only 4 songs, below the default guessMinSongs of 5.
      expect(trance.styleGuesses, isEmpty);
      expect(trance.languageGuesses, const [MixGuess(LabelKind.language, 'ja', 6)]);

      final plain = _mixWith(state, library.plain.first);
      expect(plain.styleGuesses, isEmpty);
      expect(plain.languageGuesses, isEmpty);
    });

    test('guessMinSongs comes from tuning: 4 lets the 4-song Trance guess in', () async {
      const tuning = Tuning(mixes: MixTuning(mixCount: 3, homeMixCount: 1, guessMinSongs: 4));
      final state = await _container(library.db, tuning: tuning).mixes();
      expect(_mixWith(state, library.trance.first).styleGuesses, const [
        MixGuess(LabelKind.style, 'Electronic---Trance', 4),
      ]);
    });

    test('soundMixSongProvider lists a mix\'s songs in mix order; a missing mix throws', () async {
      final container = _container(library.db);
      final state = await container.mixes();
      final calm = _mixWith(state, library.calm.first);
      final songs = await container.kept(soundMixSongsProvider(calm.mixIndex).future);
      expect([for (final song in songs) song.id], calm.songIds);
      await expectLater(
        container.kept(soundMixSongsProvider(42).future),
        throwsA(isA<StateError>()),
      );
    });
  });

  test(
    'the mix of Home\'s Row 1 song is not on Home; the search depth comes from tuning',
    () async {
      final library = await _seedLibrary(withUnanalysedSong: true);
      addTearDown(library.db.close);
      final history = PlayHistoryRepository(
        library.db,
        FixedClock(DateTime(2026, 3, 1)).asClock,
        const PlayTuning(),
      );
      // The calm song was played first, then a song with no analysis.
      await history.recordPlay(
        songId: library.calm.first,
        playedMs: 60000,
        outcome: PlayOutcome.completed,
        startedAt: DateTime(2026, 3, 1, 10),
      );
      final unanalysedId = library.plain.last + 1;
      await history.recordPlay(
        songId: unanalysedId,
        playedMs: 60000,
        outcome: PlayOutcome.completed,
        startedAt: DateTime(2026, 3, 1, 11),
      );

      // Depth 1 sees only the unanalysed song, so there is no Row 1 song: the calm mix, closest
      // to what was played, is on Home.
      const shallow = Tuning(
        mixes: MixTuning(mixCount: 3, homeMixCount: 1),
        home: HomeTuning(row1SearchDepth: 1),
      );
      final shallowState = await _container(library.db, tuning: shallow).mixes();
      expect(shallowState.onHome.single.songIds, contains(library.calm.first));

      // The default depth finds the calm song for Row 1, so its mix leaves Home.
      final deepState = await _container(library.db).mixes();
      expect(deepState.onHome.single.songIds, isNot(contains(library.calm.first)));
    },
  );

  // The page of a mix stuttered while it slid in: the labels of the whole library were read twice
  // on the UI thread. The database is set up as in the app, with SQLite in its own isolate.
  test('the labels of the library are not read on the UI thread', () async {
    final folder = Directory.systemTemp.createTempSync('mixes');
    addTearDown(() => folder.deleteSync(recursive: true));
    final reads = _LabelReads();
    final connection = NativeDatabase.createBackgroundConnection(File('${folder.path}/test.db'));
    final db = AppDatabase(
      DatabaseConnection(
        connection.executor.interceptWith(reads),
        streamQueries: connection.streamQueries,
        connectionData: connection.connectionData,
      ),
    );
    addTearDown(db.close);
    final library = await _seedLibrary(into: db);
    final container = _container(db);

    final state = await container.mixes();
    expect(reads.count, 0);
    final calm = _mixWith(state, library.calm.first);
    expect(calm.singingCount, 5);
    expect(calm.styleGuesses, const [MixGuess(LabelKind.style, 'Pop---K-pop', 6)]);

    await container.read(labelsRepositoryProvider).libraryLabels();
    expect(reads.count, 1, reason: 'the counter sees such a read');
  });

  test('an empty library has no mixes', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final state = await _container(db).mixes();
    expect(state.isEmpty, isTrue);
    expect(state.groupedSongCount, 0);
  });

  group('wording', () {
    MixView mix({
      MixMood mood = MixMood.energetic,
      List<MixGuess> styles = const [],
      List<MixGuess> languages = const [],
      List<int> songIds = const [1, 2, 3],
      MixGuess? styleWord,
    }) => MixView(
      mixIndex: 0,
      mood: mood,
      names: const ['Paper Lanterns', 'Glass River'],
      songIds: songIds,
      styleWord: styleWord,
      singingCount: 2,
      exampleSongs: const [],
      styleGuesses: styles,
      languageGuesses: languages,
      isOnHome: false,
    );
    const kpop = MixGuess(LabelKind.style, 'Pop---K-pop', 9);
    const trance = MixGuess(LabelKind.style, 'Electronic---Trance', 7);
    const ballad = MixGuess(LabelKind.style, 'Pop---Ballad', 6);
    const korean = MixGuess(LabelKind.language, 'ko', 8);

    test('titles join names with ", " and add the mood word', () {
      expect(mix().namesTitle(l10n), 'Paper Lanterns, Glass River & more');
      expect(mix().fullTitle(l10n), 'Energetic · Paper Lanterns, Glass River & more');
      expect(mix(mood: MixMood.calm).fullTitle(l10n), 'Calm · Paper Lanterns, Glass River & more');
    });

    test('no "& more" when the names are all of its songs', () {
      expect(mix(songIds: const [1, 2]).namesTitle(l10n), 'Paper Lanterns, Glass River');
      expect(mix(songIds: const [1, 2]).fullTitle(l10n), 'Energetic · Paper Lanterns, Glass River');
    });

    test('a style word follows the mood when another mix has the same mood', () {
      expect(
        mix(styleWord: kpop).fullTitle(l10n),
        'Energetic K-pop · Paper Lanterns, Glass River & more',
      );
    });

    test('"Playing from" names a mix by its mood only, without its songs', () {
      expect(mix(mood: MixMood.calm).moodName(l10n), 'Calm');
      expect(mix(styleWord: kpop).moodName(l10n), 'Energetic K-pop');
    });

    test('guess line names two styles and the top language', () {
      expect(
        mix(styles: [kpop, trance, ballad], languages: [korean]).guessLine(l10n),
        'Sounds like K-pop, Trance · mostly Korean',
      );
      expect(mix(styles: [kpop]).guessLine(l10n), 'Sounds like K-pop');
      expect(mix(languages: [korean]).guessLine(l10n), 'Mostly Korean');
      expect(mix().guessLine(l10n), isNull);
    });
  });
}
