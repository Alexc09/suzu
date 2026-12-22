import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/features/library/library_providers.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';
import 'package:music_player/features/now_playing/now_playing_view_model.dart';
import 'package:music_player/features/playlists/add_songs_view_model.dart';
import 'package:music_player/features/playlists/favourites_view_model.dart';
import 'package:music_player/features/playlists/shown_songs.dart';
import 'package:music_player/features/queue/queue_view_model.dart';
import 'package:music_player/features/stats/stats_view_model.dart';
import 'package:music_player/features/styles/style_song.dart';
import 'package:music_player/features/tag_fixes/family_fix_actions.dart';
import 'package:music_player/features/tag_fixes/fix_similar_data.dart';
import 'package:music_player/features/tag_fixes/tag_fix.dart';
import 'package:music_player/features/tag_fixes/wrong_tag_data.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../data/test_kit.dart';
import '../features/home/home_test_kit.dart';

class _Clock implements core.Clock {
  @override
  DateTime now() => _now;
}

final _now = DateTime(2026, 6, 20, 15);

/// Every page that lists songs shows a song's new title while it is open, edit after edit (Edit
/// tags, a scan). A page that keeps rows by their song ids breaks this easily.
void main() {
  const songCount = 24;
  late AppDatabase db;
  late FakePlayerService player;
  late ProviderContainer container;
  late List<int> ids;

  /// The song that is edited.
  late int edited;

  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [for (var i = 1; i <= songCount; i++) scannedSong(i)]);
    edited = ids[0];
    final random = Random(3);
    for (var i = 0; i < ids.length; i++) {
      await seedAnalysis(db, ids[i], embedding: axisEmbedding(i % 3, random, noise: 0.2));
    }
    await seedPlay(db, ids[3], _now.subtract(const Duration(hours: 1)));
    await seedPlay(db, edited, _now.subtract(const Duration(hours: 3)));
    player = FakePlayerService();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(_now).asClock),
        core.clockProvider.overrideWithValue(_Clock()),
        tuningProvider.overrideWithValue(const Tuning(mixes: MixTuning(mixCount: 3))),
        aiEnabledProvider.overrideWithValue(true),
        homeHostProvider.overrideWithValue(FakeHomeHost()),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        playerServiceProvider.overrideWithValue(player),
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore({})),
      ],
    );
    await container.read(favouritesRepositoryProvider).addFavourite(edited);
  });

  tearDown(() async {
    container.dispose();
    player.dispose();
    await db.close();
  });

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 400));

  Future<void> rename(String title) async {
    await container.read(libraryRepositoryProvider).updateSongRows({
      edited: SongsCompanion(title: Value(title)),
    });
    await settle();
  }

  /// Renames the song twice; [title] is what the open page shows for it.
  Future<void> expectFollows(String? Function() title) async {
    await settle();
    expect(title(), 'Song 1');
    await rename('New title');
    expect(title(), 'New title');
    await rename('Newer title');
    expect(title(), 'Newer title');
  }

  String? titleIn(Iterable<LibrarySong>? songs) =>
      songs?.where((song) => song.id == edited).firstOrNull?.title;

  test('Home: Recently played, Most played, Favourites', () async {
    final home = container.listen(homeViewModelProvider, (_, _) {});
    for (final (_, songs) in [
      ('Recently played', () => home.read().value!.recentlyPlayed),
      ('Favourites', () => home.read().value!.favourites),
      ('Most played', () => [for (final p in home.read().value!.mostPlayed) p.song]),
    ]) {
      await rename('Song 1');
      await expectFollows(() => songs().firstWhere((song) => song.id == edited).title);
    }
  });

  test('sound mixes: the name of a mix and its page', () async {
    final mixes = container.listen(mixesViewModelProvider, (_, _) {});
    await settle();
    // An example song, because a mix is named after its examples.
    final mix = mixes.read().value!.all.first;
    edited = mix.exampleSongs.first.id;
    await rename('Song 1');
    final page = container.listen(soundMixSongsProvider(mix.mixIndex), (_, _) {});
    await expectFollows(() {
      final inPage = page.read().value!.firstWhere((song) => song.id == edited).title;
      expect(mixes.read().value!.mix(mix.mixIndex)!.exampleSongs.first.title, inPage);
      return inPage;
    });
  });

  test('the Library, and the album, artist and folder pages', () async {
    final songs = container.listen(librarySongsByIdProvider, (_, _) {});
    await expectFollows(() => songs.read().value![edited]!.title);
  });

  test('a style page', () async {
    final songs = container.listen(styleSongsProvider(StyleSongIds(ids)), (_, _) {});
    await expectFollows(() => titleIn(songs.read().value));
  });

  test('a playlist, a smart playlist and Favourites', () async {
    final playlists = container.read(playlistRepositoryProvider);
    final id = await playlists.create('Mine');
    await playlists.addSongs(id, ids);
    final smartId = await container.read(smartPlaylistRepositoryProvider).create('Smart', const [
      SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Artist A']),
    ]);
    final playlist = container.listen(shownSongsProvider((isSmart: false, id: id)), (_, _) {});
    final smart = container.listen(shownSongsProvider((isSmart: true, id: smartId)), (_, _) {});
    final favourites = container.listen(favouritesViewModelProvider, (_, _) {});
    String? shown(ShownSongs? page) =>
        titleIn([for (final entry in page!.entries.whereType<SongEntry>()) entry.song]);
    await expectFollows(() {
      final title = shown(playlist.read().value);
      expect(shown(smart.read().value), title);
      expect(titleIn(favourites.read().songs), title);
      return title;
    });
  });

  test('Add songs: the list, its search and the ticks', () async {
    final playlists = container.read(playlistRepositoryProvider);
    final id = await playlists.create('Mine');
    final provider = addSongsViewModelProvider(id);
    final sheet = container.listen(provider, (_, _) {});
    await settle();
    container.read(provider.notifier).toggle(edited);
    await expectFollows(() => titleIn(sheet.read().shown));

    container.read(provider.notifier).search('newer');
    expect(sheet.read().matchCount, 1);
    await rename('Another title');
    expect(sheet.read().matchCount, 0);
    expect(sheet.read().query, 'newer');
    expect(sheet.read().pickedIds, [edited], reason: 'the ticks stay');
  });

  test('the queue: the current song, the songs before it and Up next', () async {
    final queue = container.listen(queueViewModelProvider, (_, _) {});
    final songs = await container.read(libraryRepositoryProvider).songsByIds(ids);
    await player.setQueue([
      for (final song in songs)
        QueueItem(
          songId: song.id,
          mediaStoreId: song.mediaStoreId,
          uri: 'content://songs/${song.id}',
          title: song.title,
          artist: song.artist,
          album: song.album,
          durationMs: song.durationMs,
        ),
    ], startIndex: 1);
    for (final (current, title) in [
      (ids[1], () => queue.read()!.history.first.song.title),
      (ids[0], () => queue.read()!.current!.title),
    ]) {
      await player.skipToIndex(ids.indexOf(current));
      await rename('Song 1');
      await expectFollows(title);
    }
    edited = ids[5];
    await rename('Song 1');
    await expectFollows(
      () => queue.read()!.upNext.firstWhere((entry) => entry.song.id == edited).song.title,
    );
  });

  test('the empty queue\'s number of songs in the library', () async {
    final count = container.listen(queueLibrarySongCountProvider, (_, _) {});
    final library = container.read(libraryRepositoryProvider);
    await settle();
    expect(count.read().value, songCount);
    await library.setSongsMissing([ids[1]], isMissing: true);
    await settle();
    expect(count.read().value, songCount - 1);
    await library.setSongsMissing([ids[1]], isMissing: false);
    await settle();
    expect(count.read().value, songCount);
  });

  test('Your stats, Now playing and Song info, More like this', () async {
    final stats = container.listen(statsListeningProvider, (_, _) {});
    final info = container.listen(nowPlayingSongProvider(edited), (_, _) {});
    await expectFollows(() {
      final title = info.read().value!.song.title;
      expect(stats.read().value!.mostPlayed.firstWhere((song) => song.id == edited).title, title);
      return title;
    });

    final moreLike = container.listen(moreLikeThisProvider(ids[3]), (_, _) {});
    await settle();
    edited = moreLike.read().value!.first.song.id;
    await rename('Song 1');
    await expectFollows(
      () => moreLike.read().value!.firstWhere((row) => row.song.id == edited).song.title,
    );
  });

  test('the "Wrong tag?" sheets and "Fix similar songs too?"', () async {
    final wrongTag = container.listen(wrongTagDataProvider(edited), (_, _) {});
    final wrongMood = container.listen(
      familyFixDataProvider((songId: edited, family: TagFamily.mood)),
      (_, _) {},
    );
    final similar = container.listen(
      similarSongsProvider(
        SimilarFixRequest(
          fixedSongId: ids[1],
          choice: const StyleChoice('Pop---K-pop'),
          songIds: [edited, ids[2]],
          aiLanguageCode: null,
          aiTopStyle: null,
        ),
      ),
      (_, _) {},
    );
    await expectFollows(() {
      final title = wrongTag.read().value!.title;
      expect(wrongMood.read().value!.title, title);
      expect(similar.read().value!.firstWhere((song) => song.id == edited).title, title);
      return title;
    });
    await container.read(libraryRepositoryProvider).setSongsMissing([edited], isMissing: true);
    await settle();
    expect([for (final song in similar.read().value!) song.id], [ids[2]]);
  });
}
