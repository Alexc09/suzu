import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/format/folder_name.dart';
import '../../core/format/mix_reason.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/list_source.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/config/tuning.dart';
import '../../data/database/app_database.dart';
import '../../data/logic/home_mix_pick.dart' show ScoredMix;
import '../../data/logic/labels.dart' show LibraryLabels;
import '../../data/logic/mix_guesses.dart';
import '../../data/logic/recent_style.dart';
import '../../data/logic/similarity.dart';
import '../../data/logic/sound_mixes.dart';
import '../../data/providers.dart' hide clockProvider;
import '../../data/settings/hidden_mixes_store.dart';
import '../../data/settings/settings_providers.dart';
import '../../data/settings/shown_mixes_store.dart';
import '../../platform/music_access.dart';
import '../../platform/providers.dart';
import 'home_host.dart';
import 'home_state.dart';

/// Loads everything Home shows; row sizes and the mix strip rule come from `home` in tuning.json
/// (spec §4.1, §6.13). Reloads when favourites change, when a finished song is saved, when the
/// songs change (a scan, a tag edit, Delete from phone and its Undo) and when the AI switch
/// changes; the app also reloads it when it comes back at another time of day. Missing songs (file
/// gone or deleted from the phone) are never shown.
class HomeViewModel extends AsyncNotifier<HomeState> {
  @override
  Future<HomeState> build() async {
    // New on-phone tags arrive in batches: reload with them (the sound data cache is fresh).
    ref.watch(analysisResultsRevisionProvider);
    final isAiOn = ref.watch(aiEnabledProvider);
    final hiddenMixes = ref.watch(hiddenMixesProvider.future);
    _reloadOnChanges();
    final loadedAt = ref.read(clockProvider).now();
    final sizes = ref.read(tuningProvider).home;
    final library = ref.read(libraryRepositoryProvider);
    final history = ref.read(playHistoryRepositoryProvider);
    final hasMusicAccess = await ref.read(libraryServiceProvider).hasAudioPermission();
    final songCount = await library.presentSongCount();
    final folderCount = await _folderCount();
    final recentIds = await history.recentlyPlayedSongIds(sizes.row1SearchDepth);
    final favouriteIds = await ref.read(favouritesRepositoryProvider).watchFavouriteSongIds().first;
    final mostPlayed = await history.mostPlayedThisMonth(sizes.mostPlayedCount);

    final shownRecent = recentIds.take(sizes.recentlyPlayedCount).toList();
    final shownFavourites = favouriteIds.take(sizes.favouritesCount).toList();
    final ai = isAiOn ? await _loadAi(recentIds, sizes, await hiddenMixes) : null;
    final songs = await _songsById({
      ...shownRecent,
      ...shownFavourites,
      for (final played in mostPlayed) played.songId,
      ...?ai?.songIds,
    });

    List<HomeSong> present(Iterable<int> ids) => [for (final id in ids) ?songs[id]];
    return HomeState(
      hasMusicAccess: hasMusicAccess,
      songCount: songCount,
      folderCount: folderCount,
      analysedSongCount: ai?.analysedCount ?? 0,
      recentlyPlayed: present(shownRecent),
      favourites: present(shownFavourites),
      favouriteCount: favouriteIds.length,
      mostPlayed: [
        for (final played in mostPlayed)
          if (songs[played.songId] case final song?) (song: song, playCount: played.playCount),
      ],
      hasHistory: recentIds.isNotEmpty,
      moreLikeRow: ai?.moreLike(songs),
      mixRows: ai?.mixRows(songs) ?? const [],
      mixCount: ai?.mixCount ?? 0,
      mixReason: ai?.reason ?? MixReasonKind.library,
      recentStyle: ai?.recentStyle,
      partOfDay: partOfDayAt(loadedAt.hour),
      loadedAt: loadedAt,
    );
  }

  /// Folders as Library › Folders counts them: one per folder under the music root, the root
  /// itself included when songs sit there ("Music/Anime/OST/" and "Music/" are two).
  Future<int> _folderCount() async {
    final paths = await ref.read(libraryRepositoryProvider).presentRelativePaths();
    return {for (final path in paths) folderName(path)}.length;
  }

  void _reloadOnChanges() {
    // Plays: after the play is saved, not on the player's event, so the rows already include it.
    final db = ref.read(databaseProvider);
    final changes = db
        .tableUpdates(TableUpdateQuery.onAllTables([db.favourites, db.playEvents, db.songs]))
        .listen((_) => ref.invalidateSelf());
    ref.onDispose(changes.cancel);
  }

  Future<Map<int, HomeSong>> _songsById(Set<int> ids) async {
    if (ids.isEmpty) return const {};
    final rows = await ref.read(libraryRepositoryProvider).songsByIds(ids);
    return {
      for (final Song row in rows)
        if (!row.isMissing)
          row.id: HomeSong(
            id: row.id,
            mediaStoreId: row.mediaStoreId,
            title: row.title,
            artist: row.artist,
          ),
    };
  }

  Future<_AiRows?> _loadAi(
    List<int> recentIds,
    HomeTuning sizes,
    List<String> hiddenMixCodes,
  ) async {
    final sound = ref.read(soundRepositoryProvider);
    final matrix = await sound.embeddingMatrix();
    if (matrix.songCount == 0) return null;
    // A long mix's tags are a blend that matches almost anything, so no row is built from one
    // and none is suggested (design §1k).
    final mixIds = await ref.read(songFactsRepositoryProvider).mixSongIds();
    final seedId = await sound.newestPlayedSongWithSoundTags(excluding: mixIds);
    final nearest = seedId == null
        ? const <SimilarSong>[]
        : await sound.similarSongs(seedId, sizes.moreLikeCount, excluding: mixIds);
    final shownMixes = ref.read(shownMixesStoreProvider);
    final pick = await sound.homeMixes(
      shownYesterdayMixIndexes: await shownMixes.shownYesterday(),
      row1SongId: seedId,
      hiddenMixCodes: hiddenMixCodes,
      excludingPlayed: mixIds,
    );
    await _recordShown(shownMixes, pick.shown);
    final library = ref.read(libraryRepositoryProvider);
    final missingIds = await library.missingSongIds();
    final stripCandidates = {
      for (final scored in pick.shown)
        ...scored.mix.songIds
            .where((id) => !missingIds.contains(id))
            .take(sizes.mixStripSongCount * 2),
    };
    final candidateRows = await library.presentSongsByIds(stripCandidates);
    final lengthById = {for (final row in candidateRows) row.id: row.durationMs};
    List<int> strip(SoundMix mix) => _mixStrip(mix, lengthById, missingIds, sizes);
    final tuning = ref.read(tuningProvider).mixes;
    final now = ref.read(clockProvider).now();
    final (:labels, singingSongIds: _) = await ref
        .read(labelsRepositoryProvider)
        .labelsWithSingingInBackground();
    final all = [...pick.shown, ...pick.others, ...pick.hidden];
    final styleWords = _mixStyleWords(all, missingIds, tuning, labels);
    return _AiRows(
      analysedCount: matrix.songIds.where((id) => !mixIds.contains(id)).length,
      seedId: seedId,
      nearestIds: [for (final similar in nearest) similar.songId],
      mixes: [
        for (final scored in pick.shown)
          (
            mix: scored.mix,
            strip: strip(scored.mix),
            presentCount: scored.mix.songIds.where((id) => !missingIds.contains(id)).length,
          ),
      ],
      mixCount: all.length,
      reason: recentIds.isEmpty
          ? MixReasonKind.library
          : tuning.isLateNight(now.hour)
          ? MixReasonKind.recentListeningLateNight
          : MixReasonKind.recentListening,
      exampleNames: ref.read(homeHostProvider).mixExampleNames,
      styleWords: styleWords,
      recentStyle: recentStyleName(
        recentIds.where((id) => !mixIds.contains(id)).take(tuning.recentSongsForCloseness).toList(),
        labels.stylesBySongId,
      ),
    );
  }

  /// Home shows also when this can't be saved, as on a full phone: tomorrow the same mixes may come again.
  Future<void> _recordShown(ShownMixesStore store, List<ScoredMix> shown) async {
    try {
      await store.recordShown([for (final scored in shown) scored.mix.mixIndex]);
    } on Exception catch (error) {
      debugPrint('Home: could not save which mixes it showed: $error');
    }
  }

  /// The style words that tell same-mood mixes apart, from every mix's present songs, so Home
  /// names a mix exactly as the Sound mixes pages do.
  Map<int, String> _mixStyleWords(
    List<ScoredMix> all,
    Set<int> missingIds,
    MixTuning tuning,
    LibraryLabels labels,
  ) {
    final words = mixStyleWords([
      for (final scored in all)
        if (scored.mix.songIds.where((id) => !missingIds.contains(id)).toList() case final present
            when present.isNotEmpty)
          (
            mixIndex: scored.mix.mixIndex,
            mood: scored.mix.mood,
            styles: mixGuesses(present, labels, minSongs: tuning.guessMinSongs).styles,
          ),
    ]);
    return {for (final MapEntry(:key, :value) in words.entries) key: value.displayName};
  }

  /// The present examples, then the most typical present songs, skipping very long files, up to
  /// `mixStripSongCount`.
  List<int> _mixStrip(
    SoundMix mix,
    Map<int, int> lengthById,
    Set<int> missingIds,
    HomeTuning sizes,
  ) {
    final maxLengthMs = sizes.mixStripMaxSongSeconds * Duration.millisecondsPerSecond;
    final strip = <int>[
      for (final id in mix.exampleSongIds)
        if (!missingIds.contains(id)) id,
    ];
    for (final id in mix.songIds) {
      if (strip.length >= sizes.mixStripSongCount) break;
      final lengthMs = lengthById[id];
      if (strip.contains(id) || lengthMs == null) continue;
      if (lengthMs > maxLengthMs) continue;
      strip.add(id);
    }
    return strip.take(max(sizes.mixStripSongCount, mix.exampleSongIds.length)).toList();
  }

  /// "Hide this row" on a sound mix: another mix takes its place. Returns the undo.
  Future<Future<void> Function()> hideMix(int mixIndex) async {
    final mixes = await ref.read(soundRepositoryProvider).soundMixes();
    final hiddenMixes = ref.read(hiddenMixesProvider.notifier);
    final code = await hiddenMixes.hide(mixes.firstWhere((mix) => mix.mixIndex == mixIndex));
    return () => hiddenMixes.showAgain(code);
  }

  /// Gives music access back (the banner's "Turn it back on"), then reloads.
  Future<void> requestMusicAccess() async {
    await turnOnMusicAccess(ref);
    if (ref.mounted) ref.invalidateSelf();
  }

  /// Plays [song] and goes on through the whole library ([HomeHost.playFromLibrary]).
  Future<void> playFromLibrary(HomeSong song) =>
      ref.read(homeHostProvider).playFromLibrary(song.id);

  /// Plays a row that is a list of its own: Favourites, or a sound mix.
  Future<void> play(
    List<HomeSong> songs,
    int index,
    String listName, {
    required ListSource source,
    int? listId,
  }) => ref
      .read(homeHostProvider)
      .playSongs(
        [for (final song in songs) song.id],
        listName: listName,
        startIndex: index,
        source: source,
        listId: listId,
      );
}

/// The AI part of Home before the song rows are known.
class _AiRows {
  _AiRows({
    required this.analysedCount,
    required this.seedId,
    required this.nearestIds,
    required this.mixes,
    required this.mixCount,
    required this.reason,
    required this.exampleNames,
    required this.styleWords,
    required this.recentStyle,
  });

  final int analysedCount;
  final int? seedId;
  final List<int> nearestIds;

  /// Each shown mix, its strip, and how many of its songs are present.
  final List<({SoundMix mix, List<int> strip, int presentCount})> mixes;
  final int mixCount;
  final MixReasonKind reason;
  final List<String> Function(List<String> titles) exampleNames;
  final Map<int, String> styleWords;

  /// The style most of the last played songs share, for the line under the mixes.
  final String? recentStyle;

  Set<int> get songIds => {?seedId, ...nearestIds, for (final mix in mixes) ...mix.strip};

  HomeMoreLikeRow? moreLike(Map<int, HomeSong> songs) {
    final seed = seedId == null ? null : songs[seedId];
    final strip = [for (final id in nearestIds) ?songs[id]];
    if (seed == null || strip.isEmpty) return null;
    return HomeMoreLikeRow(seed: seed, songs: strip);
  }

  List<HomeMixRow> mixRows(Map<int, HomeSong> songs) => [
    for (final (:mix, :strip, :presentCount) in mixes)
      if (presentCount > 0)
        HomeMixRow(
          mixIndex: mix.mixIndex,
          mood: mix.mood,
          styleWord: styleWords[mix.mixIndex],
          names: mixRowNames(
            exampleNames,
            exampleTitles: [
              for (final id in mix.exampleSongIds)
                if (songs[id] case final song?) song.title,
            ],
            otherTitles: [
              for (final id in strip)
                if (!mix.exampleSongIds.contains(id))
                  if (songs[id] case final song?) song.title,
            ],
          ),
          songCount: presentCount,
          songs: [for (final id in strip) ?songs[id]],
        ),
  ];
}

/// The names in a mix title: from its example songs, or, when none of them gives a name (empty
/// titles), from the other songs of its strip, so the title never reads "Calm ·  & more".
List<String> mixRowNames(
  List<String> Function(List<String> titles) exampleNames, {
  required List<String> exampleTitles,
  required List<String> otherTitles,
}) {
  final names = exampleNames(exampleTitles);
  return names.isNotEmpty ? names : exampleNames(otherTitles);
}

final homeViewModelProvider = AsyncNotifierProvider<HomeViewModel, HomeState>(HomeViewModel.new);

/// Cover size asked for Home's covers (the carousel's large item is about 250 dp).
const int homeArtworkPx = 512;
