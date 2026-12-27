import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/widgets.dart';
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
  bool operator ==(Object other) => other is LyricsShown && other.lyrics == lyrics;

  @override
  int get hashCode => lyrics.hashCode;
}

/// No lyrics on the phone. While online lyrics are off, the view shows "Turn on online
/// lyrics" whatever [lookup] says.
final class LyricsMissing extends LyricsViewState {
  const LyricsMissing(this.lookup);
  final OnlineLookup lookup;

  @override
  bool operator ==(Object other) => other is LyricsMissing && other.lookup == lookup;

  @override
  int get hashCode => lookup.hashCode;
}

/// The lyrics of the song [songId] for Now playing's lyrics mode. Reading them never uses the
/// network; [findOnline] is the only online call and runs only on the user's tap, and only
/// while online lyrics are on.
///
/// While the view is open the lyrics are read again when the song's row changes (Edit tags, Trim, a
/// rescan), when an online lookup saved lyrics (one started before the view was closed and opened
/// again), when "Wrong lyrics" or its Undo changed them, and when the app comes back to the front (another app can have put a `.lrc` file there).
class LyricsViewModel extends AsyncNotifier<LyricsViewState> {
  LyricsViewModel(this.songId);

  final int songId;

  /// Only the last of several reads counts.
  int _readCount = 0;

  /// What the lyrics shown were read for.
  LyricsTrack? _shownTrack;

  @override
  Future<LyricsViewState> build() async {
    final db = ref.watch(databaseProvider);
    final songs = db.tableUpdates(TableUpdateQuery.onTable(db.songs)).listen((_) => _readAgain());
    ref.onDispose(songs.cancel);
    final lifecycle = AppLifecycleListener(onResume: _readAgain);
    ref.onDispose(lifecycle.dispose);
    final repository = await ref.watch(lyricsRepositoryProvider.future);
    if (ref.mounted) {
      final saves = repository.savedChanges.listen((_) => _readAgain());
      ref.onDispose(saves.cancel);
    }
    return _read(repository, _shownTrack = await _track());
  }

  /// What is shown stays until the new answer is there, and when that says the same.
  Future<void> _readAgain() async {
    final read = ++_readCount;
    final LyricsTrack track;
    final LyricsViewState next;
    try {
      await future.then<void>((_) {}, onError: (_) {}); // The first read, whatever came of it.
      if (!ref.mounted || read != _readCount) return;
      final repository = await ref.read(lyricsRepositoryProvider.future);
      track = await _track();
      next = await _read(repository, track);
    } on Object catch (error) {
      // Gone from the library, or its file can't be read now: what is shown stays.
      debugPrint('Lyrics of song $songId not read again: $error');
      return;
    }
    if (!ref.mounted || read != _readCount) return;
    final current = state.value;
    // A running lookup, and "No internet" and such, are known only here.
    final isLookupKept =
        next is LyricsMissing &&
        (current == const LyricsMissing(OnlineLookup.searching) ||
            current is LyricsMissing &&
                next.lookup == OnlineLookup.notSearched &&
                track.signature == _shownTrack?.signature);
    if (isLookupKept) return;
    _shownTrack = track;
    if (next != current) state = AsyncData(next);
  }

  Future<LyricsViewState> _read(LyricsRepository repository, LyricsTrack track) async {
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
    final LyricsViewState? onPhoneNow;
    try {
      repository = await ref.read(lyricsRepositoryProvider.future);
      final track = await _track();
      result = await repository.findOnline(track, bypassNotFound: isAgain);
      if (!ref.mounted) return;
      // The answer is for the tags the song had when the lookup began, and a lyrics file can have
      // come meanwhile.
      final trackNow = await _track();
      if (!ref.mounted) return;
      final isSameTags = trackNow.signature == track.signature;
      final isAnswerRead = result is OnlineLyricsFound || state.value is LyricsShown || !isSameTags;
      final onPhone = isAnswerRead ? await _read(repository, trackNow) : null;
      // Found, but not saved, as on a full phone: the answer itself is shown.
      final isOnlyAnswer = onPhone is LyricsMissing && result is OnlineLyricsFound && isSameTags;
      onPhoneNow = isOnlyAnswer ? null : onPhone;
      _shownTrack = trackNow;
    } on Object catch (error, stack) {
      // Not a network problem (those come back as results): a broken cache folder, say.
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
      if (ref.mounted) {
        state = const AsyncData(LyricsMissing(OnlineLookup.unreachable));
      }
      return;
    }
    if (!ref.mounted) return;
    _readCount++;
    state = AsyncData(
      onPhoneNow ??
          switch (result) {
            OnlineLyricsFound(:final lyrics) => LyricsShown(lyrics),
            OnlineLyricsNotFound(isInstrumental: true) => const LyricsMissing(
              OnlineLookup.instrumental,
            ),
            OnlineLyricsNotFound() => const LyricsMissing(OnlineLookup.notFound),
            OnlineLyricsNoInternet() => const LyricsMissing(OnlineLookup.noInternet),
            OnlineLyricsUnreachable() => const LyricsMissing(OnlineLookup.unreachable),
            // The switch went off between the tap and the lookup: back to "Turn on online lyrics".
            OnlineLyricsTurnedOff() => const LyricsMissing(OnlineLookup.notSearched),
          },
    );
  }

  /// "Wrong lyrics": the lyrics from LRCLIB go and are not found again. The Undo works also after the
  /// view closed; null when there was nothing to take away.
  Future<Future<void> Function()?> refuseLyrics() async {
    final track = _shownTrack;
    if (track == null) return null;
    final repository = await ref.read(lyricsRepositoryProvider.future);
    return repository.refuse(track);
  }

  Future<LyricsTrack> _track() async {
    final rows = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (rows.isEmpty) throw StateError('Song $songId is not in the library.');
    return lyricsTrackOf(rows.single);
  }
}

final lyricsViewProvider = AsyncNotifierProvider.autoDispose
    .family<LyricsViewModel, LyricsViewState, int>(LyricsViewModel.new);
