import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/lyrics/lyrics_models.dart';
import '../../../data/lyrics/lyrics_providers.dart';
import '../../../data/lyrics/lyrics_repository.dart';
import '../../../data/lyrics/lyrics_settings.dart';
import '../../../data/lyrics/lyrics_track.dart';
import '../../../data/lyrics/online_lyrics_result.dart';
import '../../../data/providers.dart';

/// Where the online lookup of a song without lyrics stands (design `renderLyrics`: lyrSearch).
enum OnlineLookup {
  /// Nothing looked up yet: "Find lyrics online".
  notSearched,

  /// "Searching LRCLIB…".
  searching,

  /// "LRCLIB has no lyrics for this song" + "Search again".
  notFound,

  /// LRCLIB marks the song as having no singing (placeholder wording) + "Search again".
  instrumental,

  /// "No internet connection. Lyrics lookups need it" + "Try again".
  noInternet,

  /// "Couldn't reach LRCLIB. Try again later" + "Try again".
  unreachable,
}

/// What the lyrics view of one song shows.
@immutable
sealed class LyricsViewState {
  const LyricsViewState();
}

/// The song has lyrics: on the phone, or found online earlier or just now.
final class LyricsShown extends LyricsViewState {
  const LyricsShown(this.lyrics);
  final SongLyrics lyrics;

  /// "Lyrics from LRCLIB" under the lyrics.
  bool get isFromLrclib => lyrics.source == LyricsSource.lrclib;

  @override
  bool operator ==(Object other) =>
      other is LyricsShown && other.lyrics == lyrics;

  @override
  int get hashCode => lyrics.hashCode;
}

/// No lyrics on the phone. While online lyrics are off, the view shows "Turn on online
/// lyrics" whatever [lookup] says.
final class LyricsMissing extends LyricsViewState {
  const LyricsMissing(this.lookup);
  final OnlineLookup lookup;

  @override
  bool operator ==(Object other) =>
      other is LyricsMissing && other.lookup == lookup;

  @override
  int get hashCode => lookup.hashCode;
}

/// The lyrics of the song [songId] for Now playing's lyrics mode. Reading them never uses the
/// network; [findOnline] is the only online call and runs only on the user's tap, and only
/// while online lyrics are on.
class LyricsViewModel extends AsyncNotifier<LyricsViewState> {
  LyricsViewModel(this.songId);

  final int songId;

  @override
  Future<LyricsViewState> build() async {
    final repository = await ref.watch(lyricsRepositoryProvider.future);
    final track = await _track();
    final lyrics = await repository.lyricsFor(track);
    if (lyrics != null) return LyricsShown(lyrics);
    final saved = await repository.savedOnlineResult(track);
    return LyricsMissing(switch (saved) {
      OnlineLyricsNotFound(isInstrumental: true) => OnlineLookup.instrumental,
      OnlineLyricsNotFound() => OnlineLookup.notFound,
      _ => OnlineLookup.notSearched,
    });
  }

  /// "Find lyrics online" ([isAgain] false), "Search again" and "Try again" ([isAgain] true:
  /// asks LRCLIB even when an earlier lookup found nothing). Does nothing while online lyrics
  /// are off, while a lookup runs, or when the song already has lyrics.
  Future<void> findOnline({bool isAgain = false}) async {
    final current = state.value;
    if (current is! LyricsMissing || current.lookup == OnlineLookup.searching) {
      return;
    }
    if (!ref.read(lyricsSettingsProvider).isOnlineLookupOn) return;
    state = const AsyncData(LyricsMissing(OnlineLookup.searching));
    final LyricsRepository repository;
    final OnlineLyricsResult result;
    try {
      repository = await ref.read(lyricsRepositoryProvider.future);
      result = await repository.findOnline(
        await _track(),
        bypassNotFound: isAgain,
      );
    } on Object catch (error, stack) {
      // Not a network problem (those come back as results): a broken cache folder, say.
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
      if (ref.mounted) {
        state = const AsyncData(LyricsMissing(OnlineLookup.unreachable));
      }
      return;
    }
    if (!ref.mounted) return;
    state = AsyncData(switch (result) {
      OnlineLyricsFound(:final lyrics) => LyricsShown(lyrics),
      OnlineLyricsNotFound(isInstrumental: true) => const LyricsMissing(
        OnlineLookup.instrumental,
      ),
      OnlineLyricsNotFound() => const LyricsMissing(OnlineLookup.notFound),
      OnlineLyricsNoInternet() => const LyricsMissing(OnlineLookup.noInternet),
      OnlineLyricsUnreachable() => const LyricsMissing(
        OnlineLookup.unreachable,
      ),
      // The switch went off between the tap and the lookup: back to "Turn on online lyrics".
      OnlineLyricsTurnedOff() => const LyricsMissing(OnlineLookup.notSearched),
    });
  }

  Future<LyricsTrack> _track() async {
    final rows = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (rows.isEmpty) throw StateError('Song $songId is not in the library.');
    return lyricsTrackOf(rows.single);
  }
}

final lyricsViewProvider = AsyncNotifierProvider.autoDispose
    .family<LyricsViewModel, LyricsViewState, int>(LyricsViewModel.new);
