import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/format/mix_reason.dart';
import '../../data/database/app_database.dart';
import '../../data/logic/hidden_mixes.dart';
import '../../data/logic/recent_style.dart';
import '../../data/logic/sound_mixes.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/providers.dart' hide clockProvider;
import '../../data/settings/hidden_mixes_store.dart';
import '../../data/settings/settings_providers.dart';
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
    this.styleWord,
    this.hiddenCode,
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

  /// The style that tells this mix apart from another of the same mood ([mixStyleWords]).
  final MixGuess? styleWord;

  /// For "Show on Home again"; null when the user did not hide this mix from Home.
  final String? hiddenCode;
}

@immutable
class MixesState {
  const MixesState({
    required this.groupedSongCount,
    required this.onHome,
    required this.others,
    this.hidden = const [],
    this.reason = (kind: MixReasonKind.library, recentStyle: null, partOfDay: PartOfDay.evening),
  });

  /// Songs that are in one of these mixes.
  final int groupedSongCount;

  /// The mixes Home shows now, best first.
  final List<MixView> onHome;
  final List<MixView> others;

  /// "Hidden from Home", in the order they were hidden.
  final List<MixView> hidden;

  /// Why Home shows its mixes, for the line under "On Home now".
  final MixReason reason;

  List<MixView> get all => [...onHome, ...others, ...hidden];

  bool get isEmpty => all.isEmpty;

  MixView? mix(int mixIndex) {
    for (final mix in all) {
      if (mix.mixIndex == mixIndex) return mix;
    }
    return null;
  }
}

/// Loads again after every change to the songs table, so songs deleted from the phone leave at
/// once and come back with Undo.
void _reloadOnSongChanges(Ref ref) {
  final changes = ref
      .read(libraryRepositoryProvider)
      .watchSongsChanged()
      .listen((_) => ref.invalidateSelf());
  ref.onDispose(changes.cancel);
}

/// [mix] with only its present songs (missing and deleted ones left out); null when none is.
SoundMix? _presentPart(SoundMix mix, Set<int> missingIds) {
  if (missingIds.isEmpty) return mix;
  final songIds = [
    for (final id in mix.songIds)
      if (!missingIds.contains(id)) id,
  ];
  if (songIds.isEmpty) return null;
  return SoundMix(
    mixIndex: mix.mixIndex,
    songIds: songIds,
    centre: mix.centre,
    energyMean: mix.energyMean,
    mood: mix.mood,
    exampleSongIds: [
      for (final id in mix.exampleSongIds)
        if (!missingIds.contains(id)) id,
    ],
  );
}

/// Loads every sound mix with its names, guesses and whether Home shows it (spec §4.2). Songs
/// that are missing (file gone or deleted from the phone) are left out of every mix.
class MixesViewModel extends AsyncNotifier<MixesState> {
  @override
  Future<MixesState> build() async {
    // New tags and the user's fixes change the mixes' names and guesses.
    ref.watch(analysisResultsRevisionProvider);
    _reloadOnSongChanges(ref);
    final hiddenCodes = await ref.watch(hiddenMixesProvider.future);
    final sound = ref.read(soundRepositoryProvider);
    final missingIds = await ref.read(libraryRepositoryProvider).missingSongIds();
    final tuning = ref.read(tuningProvider);
    // The pick below scores the whole mixes and leaves out those under `minSongs` (so it matches
    // Home); the pages show their present part.
    final presentByIndex = {
      for (final mix in await sound.soundMixes())
        if (mix.songIds.length >= tuning.mixes.minSongs)
          mix.mixIndex: ?_presentPart(mix, missingIds),
    };
    final mixes = presentByIndex.values;
    if (mixes.isEmpty) {
      return const MixesState(groupedSongCount: 0, onHome: [], others: []);
    }
    // The same Row 1 song, "shown yesterday" mixes and long mixes left out as Home, so "On Home
    // now" matches Home.
    final longMixIds = await ref.read(songFactsRepositoryProvider).mixSongIds();
    final pick = await sound.homeMixes(
      shownYesterdayMixIndexes: await ref.read(shownMixesStoreProvider).shownYesterday(),
      row1SongId: await sound.newestPlayedSongWithSoundTags(excluding: longMixIds),
      hiddenMixCodes: hiddenCodes,
      excludingPlayed: longMixIds,
    );
    final hiddenCodeByIndex = matchHiddenMixes(await sound.soundMixes(), hiddenCodes);
    final (:labels, :singingSongIds) = await ref
        .read(labelsRepositoryProvider)
        .labelsWithSingingInBackground();
    final recentIds = await ref
        .read(playHistoryRepositoryProvider)
        .recentlyPlayedSongIds(tuning.home.row1SearchDepth);
    final hour = ref.read(clockProvider).now().hour;
    final MixReason reason = (
      kind: recentIds.isEmpty
          ? MixReasonKind.library
          : tuning.mixes.isLateNight(hour)
          ? MixReasonKind.recentListeningLateNight
          : MixReasonKind.recentListening,
      recentStyle: recentStyleName(
        recentIds
            .where((id) => !longMixIds.contains(id))
            .take(tuning.mixes.recentSongsForCloseness)
            .toList(),
        labels.stylesBySongId,
      ),
      partOfDay: partOfDayAt(hour),
    );
    final exampleIds = {for (final mix in mixes) ...mix.exampleSongIds};
    final exampleRows = await ref.read(libraryRepositoryProvider).presentSongsByIds(exampleIds);
    final songById = {for (final song in exampleRows) song.id: song};
    // A mix whose examples give no name (empty titles) is named from its next songs instead,
    // so its title never reads "Calm ·  & more".
    final fallbackIds = {
      for (final mix in mixes)
        if (examplesGiveNoMixName(mix, songById))
          ...mix.songIds.take(tuning.home.mixStripSongCount),
    };
    final fallbackTitleById = {
      for (final song in await ref.read(libraryRepositoryProvider).presentSongsByIds(fallbackIds))
        song.id: song.title,
    };

    final guessesByIndex = {
      for (final mix in mixes)
        mix.mixIndex: mixGuesses(mix.songIds, labels, minSongs: tuning.mixes.guessMinSongs),
    };
    final styleWords = mixStyleWords([
      for (final mix in mixes)
        (mixIndex: mix.mixIndex, mood: mix.mood, styles: guessesByIndex[mix.mixIndex]!.styles),
    ]);

    MixView view(SoundMix mix, {required bool isOnHome}) {
      final examples = [for (final id in mix.exampleSongIds) ?songById[id]];
      final mixGuess = guessesByIndex[mix.mixIndex]!;
      return MixView(
        mixIndex: mix.mixIndex,
        mood: mix.mood,
        names: examplesGiveNoMixName(mix, songById)
            ? mixExampleNames([for (final id in mix.songIds) ?fallbackTitleById[id]])
            : mixExampleNames([for (final song in examples) song.title]),
        songIds: mix.songIds,
        singingCount: mix.songIds.where(singingSongIds.contains).length,
        exampleSongs: examples,
        styleGuesses: mixGuess.styles,
        languageGuesses: mixGuess.languages,
        isOnHome: isOnHome,
        styleWord: styleWords[mix.mixIndex],
        hiddenCode: hiddenCodeByIndex[mix.mixIndex],
      );
    }

    return MixesState(
      groupedSongCount: mixes.fold(0, (count, mix) => count + mix.songIds.length),
      reason: reason,
      onHome: [
        for (final scored in pick.shown)
          if (presentByIndex[scored.mix.mixIndex] case final mix?) view(mix, isOnHome: true),
      ],
      others: [
        for (final scored in pick.others)
          if (presentByIndex[scored.mix.mixIndex] case final mix?) view(mix, isOnHome: false),
      ],
      hidden: [
        for (final scored in pick.hidden)
          if (presentByIndex[scored.mix.mixIndex] case final mix?) view(mix, isOnHome: false),
      ],
    );
  }
}

/// True when none of [mix]'s example songs gives a name (all titles empty or missing).
bool examplesGiveNoMixName(SoundMix mix, Map<int, Song> songById) => mixExampleNames([
  for (final id in mix.exampleSongIds)
    if (songById[id] case final song?) song.title,
]).isEmpty;

final mixesViewModelProvider = AsyncNotifierProvider.autoDispose<MixesViewModel, MixesState>(
  MixesViewModel.new,
);

/// The mixes for code outside the pages (Search, Android Auto). The view model frees itself
/// when nobody listens, and a build freed halfway fails, so this listens until it has loaded
/// (design review A06: Search lost every mix that way).
Future<MixesState> readMixesOnce(Ref ref) async {
  final subscription = ref.listen(mixesViewModelProvider.future, (_, _) {});
  try {
    return await subscription.read();
  } finally {
    subscription.close();
  }
}

/// Every present song of one mix as database rows, most typical first; loads again when the
/// songs change (Delete from phone and its Undo).
final soundMixSongsProvider = FutureProvider.autoDispose.family<List<Song>, int>((
  ref,
  mixIndex,
) async {
  _reloadOnSongChanges(ref);
  final mixes = await ref.read(soundRepositoryProvider).soundMixes();
  final mix = mixes.where((m) => m.mixIndex == mixIndex).firstOrNull;
  if (mix == null) throw StateError('There is no sound mix $mixIndex.');
  final rows = await ref.read(libraryRepositoryProvider).presentSongsByIds(mix.songIds);
  final byId = {for (final song in rows) song.id: song};
  return [for (final id in mix.songIds) ?byId[id]];
});

/// Cover size asked for mix covers (104 dp at most, about 3×).
const int mixArtworkPx = 320;
