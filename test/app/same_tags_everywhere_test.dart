import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/now_playing/now_playing_view_model.dart';
import 'package:music_player/features/now_playing/song_tags.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/styles/styles_providers.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/library_tags.dart';

import '../data/test_kit.dart';

/// Song info, Library › Styles, Search, Filter and smart playlists read the AI's tags in their own
/// ways. One made-up library goes through all of them, and they must agree.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
      ],
    );
    ids = await seedSongs(db, [for (var i = 1; i <= 4; i++) scannedSong(i)]);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<T> read<T>(FutureProvider<T> provider) async {
    final listening = container.listen(provider.future, (_, _) {});
    final value = await listening.read();
    listening.close();
    return value;
  }

  Future<SongTags> songInfoOf(int songId) async {
    final listening = container.listen(nowPlayingSongProvider(songId).future, (_, _) {});
    final song = await listening.read();
    listening.close();
    return song.tags!;
  }

  Future<SearchLabelSets> searchLabels() async =>
      SearchLabelSets.fromFacts(await container.read(songFactsRepositoryProvider).libraryFacts());

  Future<Set<int>> filtered(FilterSelection selection) async {
    final tags = await read(libraryTagsProvider);
    final songs = (await read(smartLibraryProvider)).songs;
    return {
      for (final song in songs)
        if (passesFilter(song, tags.filterTags[song.id], null, selection)) song.id,
    };
  }

  Future<Set<int>> ruled(SmartField field, String value) async => songIdsMatchingSmartRule(
    SmartRule(field: field, op: SmartOp.isAny, values: [value]),
    await read(smartLibraryProvider),
  ).toSet();

  test('a song has every mood from 0.7 up, and always its strongest of the first four', () async {
    Future<void> seed(int index, List<double> scores) => seedAnalysis(
      db,
      ids[index],
      embedding: axisEmbedding(0, Random(1)),
      moodRelaxed: scores[0],
      moodHappy: scores[1],
      moodSad: scores[2],
      moodAggressive: scores[3],
      soundParty: scores[4],
      soundAcoustic: scores[5],
    );
    await seed(0, [0.70, 0.90, 0.10, 0.10, 0.70, 0.10]);
    await seed(1, [0.69, 0.10, 0.10, 0.10, 0.69, 0.69]);
    await seed(2, [0.10, 0.20, 0.30, 0.10, 0.10, 0.95]);
    await seed(3, [0.40, 0.40, 0.10, 0.10, 0.10, 0.10]);
    final songsByMood = {
      SongMood.relaxed: {ids[0], ids[1], ids[3]},
      SongMood.happy: {ids[0]},
      SongMood.sad: {ids[2]},
      SongMood.aggressive: <int>{},
      SongMood.party: {ids[0]},
      SongMood.acoustic: {ids[2]},
    };

    final info = {for (final id in ids) id: await songInfoOf(id)};
    final styles = await read(stylesStateProvider);
    final search = await searchLabels();
    final ruleCounts = {
      for (final count in smartValueCounts(SmartField.mood, await read(smartLibraryProvider)))
        count.value: count.songCount,
    };
    for (final MapEntry(key: mood, value: songs) in songsByMood.entries) {
      final name = mood.name;
      expect(
        {
          for (final id in ids)
            if (info[id]!.moods.tags.contains(name)) id,
        },
        songs,
        reason: 'Song info, $name',
      );
      expect(
        {
          for (final id in ids)
            if (styles.songHasLabel(id, LabelKey(LabelKind.mood, name))) id,
        },
        songs,
        reason: 'Styles, $name',
      );
      expect(
        search.idsOf(SearchBlockKey(SearchBlockKind.mood, name)),
        songs,
        reason: 'Search, $name',
      );
      expect(await filtered(FilterSelection(moods: {mood})), songs, reason: 'Filter, $name');
      expect(await ruled(SmartField.mood, name), songs, reason: 'smart rule, $name');
      expect(ruleCounts[name], songs.length, reason: 'smart rule count, $name');
    }
  });

  test('a hidden language is offered nowhere, and a choice made before keeps its songs', () async {
    for (final (index, code) in ['ja', 'ja', 'ko', 'ko'].indexed) {
      await seedAnalysis(
        db,
        ids[index],
        embedding: axisEmbedding(0, Random(1)),
        languageCode: code,
      );
    }
    await container
        .read(labelsRepositoryProvider)
        .addFix(
          const UserLabelFix(
            songId: null,
            field: LabelField.language,
            action: LabelFixAction.hide,
            value: 'ja',
          ),
        );

    expect((await songInfoOf(ids[0])).language, isA<LanguageHiddenByYou>());
    expect((await songInfoOf(ids[2])).language, isA<LanguageShown>());

    final library = await read(smartLibraryProvider);
    List<String> inRuleSheet({List<String> picked = const []}) => [
      for (final count in smartValueCounts(SmartField.language, library, picked: picked))
        count.value,
    ];
    final offered = {
      'Styles': [
        for (final label in (await read(
          stylesStateProvider,
        )).visible(LabelKind.language, nameOf: (key) => key.label))
          label.key.label,
      ],
      'Search': [
        for (final offer in (await searchLabels()).offers)
          if (offer.key.kind == SearchBlockKind.language) offer.key.value,
      ],
      'Filter': [
        for (final count in (await read(libraryTagsProvider)).labels.languageCounts) count.label,
      ],
      'smart rule': inRuleSheet(),
    };
    for (final MapEntry(key: place, value: languages) in offered.entries) {
      expect(languages, ['ko'], reason: place);
    }
    expect(inRuleSheet(picked: ['ja']), ['ja', 'ko'], reason: 'a saved rule can be unticked');

    final japanese = {ids[0], ids[1]};
    const key = SearchBlockKey(SearchBlockKind.language, 'ja');
    expect((await searchLabels()).idsOf(key), japanese, reason: 'Search');
    expect(await filtered(const FilterSelection(languages: {'ja'})), japanese, reason: 'Filter');
    expect(await ruled(SmartField.language, 'ja'), japanese, reason: 'smart rule');
  });
}
