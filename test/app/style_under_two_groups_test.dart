import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/mix_guesses.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/settings/default_pins.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/now_playing/now_playing_view_model.dart';
import 'package:music_player/features/now_playing/song_tags.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/stats/stats_library.dart';
import 'package:music_player/features/styles/styles_providers.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/features/tag_fixes/tag_fix.dart';
import 'package:music_player/features/tag_fixes/wrong_tag_data.dart';
import 'package:music_player/features/tag_fixes/wrong_tag_options.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/library_tags.dart';

import '../data/test_kit.dart';

const _electronic = 'Electronic---Disco';
const _funk = 'Funk / Soul---Disco';
const _electronicKey = LabelKey(LabelKind.style, _electronic);
const _funkKey = LabelKey(LabelKind.style, _funk);

/// The AI has 16 style names under two groups ("Electronic---Disco", "Funk / Soul---Disco"). For
/// the user each is one style, with the same songs and the same count everywhere.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;

  /// Songs 0–4 have the Electronic Disco, 5–7 the Funk one, 8 has both, 9 is K-pop.
  late List<int> ids;
  late Set<int> disco;

  setUp(() async {
    db = inMemoryDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        sharedSettingsStoreProvider.overrideWithValue(
          InMemorySettingsStore({DefaultPinsSeeder.isSeededKey: true}),
        ),
      ],
    );
    ids = await seedSongs(db, [for (var i = 1; i <= 10; i++) scannedSong(i)]);
    disco = ids.take(9).toSet();
    for (final (index, songId) in ids.indexed) {
      await seedAnalysis(
        db,
        songId,
        embedding: axisEmbedding(0, Random(1)),
        styles: [
          if (index < 5 || index == 8) (_electronic, 0.5),
          if (index >= 5 && index <= 8) (_funk, 0.4),
          if (index == 9) ('Pop---K-pop', 0.5),
        ],
      );
    }
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<T> read<T>(FutureProvider<T> provider) async {
    container.invalidate(provider);
    final listening = container.listen(provider.future, (_, _) {});
    final value = await listening.read();
    listening.close();
    return value;
  }

  Future<StylesState> stylesState() => read(stylesStateProvider);
  StylesActions actions() => container.read(stylesActionsProvider);
  LabelsRepository labels() => container.read(labelsRepositoryProvider);

  Future<SongTags> songInfoOf(int songId) async {
    final listening = container.listen(nowPlayingSongProvider(songId).future, (_, _) {});
    final song = await listening.read();
    listening.close();
    return song.tags!;
  }

  Future<Set<int>> filtered(String style) async {
    final tags = await read(libraryTagsProvider);
    final songs = (await read(smartLibraryProvider)).songs;
    final selection = FilterSelection.none.toggleStyle(style);
    return {
      for (final song in songs)
        if (passesFilter(song, tags.filterTags[song.id], null, selection)) song.id,
    };
  }

  Future<int> addStyleFix(int? songId, LabelFixAction action, String? value) => labels().addFix(
    UserLabelFix(songId: songId, field: LabelField.style, action: action, value: value),
  );

  /// The names and counts on Library › Styles.
  Future<List<String>> tabRows() async => [
    for (final label in (await stylesState()).visible(LabelKind.style, nameOf: (key) => key.label))
      '${shortStyleName(label.key.label)} ${label.songCount}',
  ];

  test('every screen has one Disco with the same songs and count', () async {
    final state = await stylesState();
    expect(await tabRows(), ['Disco 9', 'K-pop 1']);
    for (final key in [_electronicKey, _funkKey]) {
      expect(state.songIdsOf(key).toSet(), disco, reason: 'page of $key');
      expect(state.countOf(key), 9, reason: 'count of $key');
      expect(await filtered(key.label), disco, reason: 'filter, $key');
      expect(
        songIdsMatchingSmartRule(
          SmartRule(field: SmartField.style, op: SmartOp.isAny, values: [key.label]),
          await read(smartLibraryProvider),
        ).toSet(),
        disco,
        reason: 'smart rule, $key',
      );
    }

    final facts = await container.read(songFactsRepositoryProvider).libraryFacts();
    final search = SearchLabelSets.fromFacts(facts);
    expect(
      [
        for (final offer in search.offers)
          if (offer.key.kind == SearchBlockKind.style)
            '${shortStyleName(offer.key.value)} ${offer.songCount}',
      ],
      ['Disco 9', 'K-pop 1'],
    );
    for (final label in [_electronic, _funk]) {
      expect(search.idsOf(SearchBlockKey(SearchBlockKind.style, label)), disco);
    }

    final rows = smartValueCounts(SmartField.style, await read(smartLibraryProvider));
    expect(
      [for (final r in rows) '${shortStyleName(r.value)} ${r.songCount}'],
      ['Disco 9', 'K-pop 1'],
    );
    expect(
      [
        for (final style in (await read(statsLibraryProvider)).topStyles)
          '${style.name} ${style.songCount}',
      ],
      ['Disco 9', 'K-pop 1'],
    );

    final guesses = mixGuesses(ids, facts.labels, minSongs: 1).styles;
    expect([for (final g in guesses) '${g.displayName} ${g.songCount}'], ['Disco 9', 'K-pop 1']);
  });

  test('the filter counts Disco once, also in a list with only one group of it', () async {
    final tags = await read(libraryTagsProvider);
    final songs = (await read(smartLibraryProvider)).songs;
    Map<String, int> countsOf(Set<int> songIds) => {
      for (final MapEntry(key: style, value: count) in countFilterChips(
        songs: [
          for (final song in songs)
            if (songIds.contains(song.id)) song,
        ],
        tagsBySongId: tags.filterTags,
        starsBySongId: const {},
        selection: FilterSelection.none,
      ).styleCounts.entries)
        shortStyleName(style): count,
    };
    expect(countsOf(ids.toSet()), {'Disco': 9, 'K-pop': 1});
    expect(countsOf({ids[5], ids[6]}), {'Disco': 2});
  });

  group('"Not Disco"', () {
    test('takes the song out from either group, and Undo brings it back', () async {
      for (final key in [_electronicKey, _funkKey]) {
        for (final songId in [ids[0], ids[6], ids[8]]) {
          final undo = await actions().removeSong(songId, key);
          final state = await stylesState();
          expect(state.songIdsOf(_electronicKey), isNot(contains(songId)));
          expect(state.countOf(_electronicKey), 8);
          for (final shown in [_electronicKey, _funkKey]) {
            expect(state.removedByLabel[shown]!.single.songId, songId);
          }
          undo();
          await pumpEventQueue();
          expect((await stylesState()).songIdsOf(_electronicKey), contains(songId));
        }
      }
    });

    test('"Put back" undoes it also when the song has the fix for both groups', () async {
      await addStyleFix(ids[8], LabelFixAction.remove, _electronic);
      await addStyleFix(ids[8], LabelFixAction.remove, _funk);
      final removed = (await stylesState()).removedByLabel[_electronicKey]!.single;
      await actions().putBack(removed);
      final state = await stylesState();
      expect(state.songIdsOf(_electronicKey), contains(ids[8]));
      expect(state.removedByLabel, isEmpty);
    });
  });

  group('"Hide this label"', () {
    test('hides the one Disco, and "Show again" brings it back', () async {
      await actions().hide(_electronicKey);
      expect(await tabRows(), ['K-pop 1']);
      expect((await stylesState()).hiddenFixIdsByLabel, hasLength(1));
      await actions().showAgain(_funkKey);
      expect(await tabRows(), ['Disco 9', 'K-pop 1']);
    });

    test('labels hidden before, one by one, are one hidden label', () async {
      await addStyleFix(null, LabelFixAction.hide, _electronic);
      await addStyleFix(null, LabelFixAction.hide, _funk);
      expect((await stylesState()).hiddenFixIdsByLabel, hasLength(1));
      await actions().showAgain(_electronicKey);
      expect(await tabRows(), ['Disco 9', 'K-pop 1']);
    });

    test('a label hidden before stays hidden when only the other group has songs', () async {
      await addStyleFix(null, LabelFixAction.hide, _electronic);
      for (final index in [0, 1, 2, 3, 4, 8]) {
        await addStyleFix(ids[index], LabelFixAction.clear, null);
      }
      expect(await tabRows(), ['K-pop 1']);
      expect((await labels().libraryLabels()).styleCounts.map((c) => c.label), ['Pop---K-pop']);
    });

    test('its Undo pins the label again where it was', () async {
      await actions().pin(_funkKey);
      await actions().pin(const LabelKey(LabelKind.style, 'Pop---K-pop'));
      final undo = await actions().hide(_electronicKey);
      expect((await stylesState()).pinned, hasLength(1));
      undo();
      await pumpEventQueue();
      expect((await stylesState()).pinned.first, _electronicKey);
    });
  });

  group('pins', () {
    test('Disco pinned before under both groups is one pin, to move and to unpin', () async {
      // As the app stored them while they were two labels.
      for (final (position, label) in [_electronic, 'Pop---K-pop', _funk].indexed) {
        await db.labelQueries.insertPinned(LabelKind.style, label, position);
      }
      Future<List<String>> pins() async => [
        for (final key in (await stylesState()).pinned) shortStyleName(key.label),
      ];
      expect(await pins(), ['Disco', 'K-pop']);
      await actions().movePinned(0, 1);
      expect(await pins(), ['K-pop', 'Disco']);
      await actions().unpin(_funkKey);
      expect(await pins(), ['K-pop']);
    });

    test('pinning the other group adds no second pin', () async {
      await actions().pin(_electronicKey);
      await actions().pin(_funkKey);
      expect((await stylesState()).pinned, hasLength(1));
    });
  });

  test('Song info names Disco once', () async {
    expect((await songInfoOf(ids[8])).styleNames, ['Disco']);
  });

  test('"Wrong style?" lists Disco once and marks it when picked under the other group', () async {
    await addStyleFix(ids[0], LabelFixAction.clear, null);
    await addStyleFix(ids[0], LabelFixAction.set, _funk);
    final provider = wrongTagDataProvider(ids[0]);
    final listening = container.listen(provider.future, (_, _) {});
    final data = await listening.read();
    listening.close();
    for (final query in ['', 'disco']) {
      final options = [
        for (final option in styleOptions(data, query, AppLocalizationsEn()).shown)
          if (shortStyleName(option.label) == 'Disco') option,
      ];
      expect(options, hasLength(1), reason: 'typed "$query"');
      expect(options.single.songCount, 9);
      expect(data.choiceFor(LabelField.style), StyleChoice(options.single.label));
    }
  });
}
