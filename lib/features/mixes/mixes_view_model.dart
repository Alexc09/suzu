import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/logic/home_mix_pick.dart';
import '../../data/logic/sound_mixes.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import 'mix_guesses.dart';
import 'mix_names.dart';

export '../../data/logic/sound_mixes.dart' show MixMood;
export 'mix_guesses.dart' show MixGuess;

/// One sound mix as the pages show it.
@immutable
class MixView {
  const MixView({
    required this.mixIndex,
    required this.mood,
    required this.names,
    required this.songIds,
    required this.singingCount,
    required this.exampleSongs,
    required this.styleGuesses,
    required this.languageGuesses,
    required this.isOnHome,
  });

  final int mixIndex;
  final MixMood mood;

  /// Short names from the example songs ("Paper Lanterns", "Ember Road").
  final List<String> names;

  /// Most typical song first.
  final List<int> songIds;
  final int singingCount;
  final List<Song> exampleSongs;
  final List<MixGuess> styleGuesses;
  final List<MixGuess> languageGuesses;
  final bool isOnHome;
}

@immutable
class MixesState {
  const MixesState({
    required this.groupedSongCount,
    required this.onHome,
    required this.others,
  });

  /// Songs that are in a mix (the analysed ones).
  final int groupedSongCount;

  /// The mixes Home shows now, best first.
  final List<MixView> onHome;
  final List<MixView> others;

  bool get isEmpty => onHome.isEmpty && others.isEmpty;

  MixView? mix(int mixIndex) {
    for (final mix in [...onHome, ...others]) {
      if (mix.mixIndex == mixIndex) return mix;
    }
    return null;
  }
}

/// Loads every sound mix with its names, guesses and whether Home shows it (spec §4.2).
class MixesViewModel extends AsyncNotifier<MixesState> {
  @override
  Future<MixesState> build() async {
    final sound = ref.read(soundRepositoryProvider);
    final mixes = await sound.soundMixes();
    if (mixes.isEmpty) {
      return const MixesState(groupedSongCount: 0, onHome: [], others: []);
    }
    final matrix = await sound.embeddingMatrix();
    final tuning = ref.read(tuningProvider);
    // The same search as Home's Row 1, so "On Home now" matches Home.
    final recent = await ref
        .read(playHistoryRepositoryProvider)
        .recentlyPlayedSongIds(tuning.home.row1SearchDepth);
    final row1SongId = recent.where(matrix.contains).firstOrNull;
    // "Shown yesterday" is not stored yet, so no mix gets that penalty.
    final pick = await sound.homeMixes(
      shownYesterdayMixIndexes: const {},
      row1SongId: row1SongId,
    );
    final labels = await ref.read(labelsRepositoryProvider).libraryLabels();
    final guesses = await ref
        .read(databaseProvider)
        .analysisQueries
        .presentLabelGuesses();
    final singingSongIds = {
      for (final g in guesses)
        if (g.hasVocals) g.songId,
    };
    final exampleIds = {for (final mix in mixes) ...mix.exampleSongIds};
    final exampleRows = await ref
        .read(libraryRepositoryProvider)
        .songsByIds(exampleIds);
    final songById = {for (final song in exampleRows) song.id: song};

    MixView view(ScoredMix scored, {required bool isOnHome}) {
      final mix = scored.mix;
      final examples = [for (final id in mix.exampleSongIds) ?songById[id]];
      final mixGuess = mixGuesses(
        mix.songIds,
        labels,
        minSongs: tuning.mixes.guessMinSongs,
      );
      return MixView(
        mixIndex: mix.mixIndex,
        mood: mix.mood,
        names: mixExampleNames([for (final song in examples) song.title]),
        songIds: mix.songIds,
        singingCount: mix.songIds.where(singingSongIds.contains).length,
        exampleSongs: examples,
        styleGuesses: mixGuess.styles,
        languageGuesses: mixGuess.languages,
        isOnHome: isOnHome,
      );
    }

    return MixesState(
      groupedSongCount: matrix.songCount,
      onHome: [for (final scored in pick.shown) view(scored, isOnHome: true)],
      others: [for (final scored in pick.others) view(scored, isOnHome: false)],
    );
  }
}

final mixesViewModelProvider =
    AsyncNotifierProvider.autoDispose<MixesViewModel, MixesState>(
      MixesViewModel.new,
    );

/// Every song of one mix as database rows, most typical first.
final soundMixSongsProvider = FutureProvider.autoDispose
    .family<List<Song>, int>((ref, mixIndex) async {
      final mixes = await ref.read(soundRepositoryProvider).soundMixes();
      final mix = mixes.where((m) => m.mixIndex == mixIndex).firstOrNull;
      if (mix == null) throw StateError('There is no sound mix $mixIndex.');
      final rows = await ref
          .read(libraryRepositoryProvider)
          .songsByIds(mix.songIds);
      final byId = {for (final song in rows) song.id: song};
      return [for (final id in mix.songIds) ?byId[id]];
    });

/// Cover size asked from the library for mix covers (104 dp at most, about 3×).
const int mixArtworkPx = 320;

/// A song's cover bytes, or null for the default cover.
final mixArtworkProvider = FutureProvider.autoDispose.family<Uint8List?, int>((
  ref,
  mediaStoreId,
) async {
  try {
    return await ref
        .read(libraryServiceProvider)
        .loadArtwork(mediaStoreId, mixArtworkPx);
  } on AudioPermissionDeniedException {
    return null; // Without music access the default cover shows; Home's banner says why.
  }
});
