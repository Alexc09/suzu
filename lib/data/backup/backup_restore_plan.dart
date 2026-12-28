import '../chords/own_progression.dart';
import '../logic/song_sort.dart';
import '../database/enums.dart';
import '../../platform/models.dart' show ChordModel;
import 'backup_document.dart';
import 'backup_song_matcher.dart';

/// What a restore writes, with every song already turned into this phone's song id. Pure: built
/// by [planRestore], written by `applyRestorePlan` (lib/data/queries/backup_queries.dart). A null
/// list leaves that table as it is (the backup had no such key).
class RestorePlan {
  const RestorePlan({
    this.playlists,
    this.favourites,
    this.ratings,
    this.notes,
    this.plays,
    this.labelFixes,
    this.tagFamilyFixes,
    this.pinnedLabels,
    this.smartPlaylists,
    this.ownProgressions,
    this.chordPicks,
    this.lyricShifts = const [],
  });

  final List<
    ({String name, DateTime createdAt, DateTime updatedAt, List<int> songIds, SongSortChoice? sort})
  >?
  playlists;
  final List<({int songId, DateTime addedAt})>? favourites;
  final List<({int songId, int stars, DateTime ratedAt})>? ratings;
  final List<({int songId, String words, DateTime writtenAt})>? notes;

  /// Merged into the play history, never replacing it.
  final List<
    ({int songId, DateTime startedAt, int playedMs, PlayOutcome outcome, String? playKey})
  >?
  plays;
  final List<
    ({int? songId, LabelField field, LabelFixAction action, String? value, DateTime createdAt})
  >?
  labelFixes;
  final List<
    ({int? songId, TagFamily family, LabelFixAction action, String? value, DateTime createdAt})
  >?
  tagFamilyFixes;
  final List<BackupPinnedLabel>? pinnedLabels;

  /// Replaces every smart playlist. No songs to find: their rules name no song.
  final List<BackupSmartPlaylist>? smartPlaylists;
  final List<OwnProgression>? ownProgressions;

  /// Fast or Detailed chords by song id. Replaces every pick.
  final Map<int, ChordModel>? chordPicks;

  /// See `LyricShiftQueries.fillInLyricShifts`. [songDurationMs] is the length in the backup.
  final List<({int songId, int songDurationMs, String timesKey, int shiftMs})> lyricShifts;

  /// How much of this the app shows when only the songs in [presentSongIds] have their file. The
  /// rest is saved too, and shows once its song is back (from Android's trash, for example).
  RestoredCounts countsShownWith(Set<int> presentSongIds) {
    bool isShown(int? songId) => songId == null || presentSongIds.contains(songId);
    return (
      favourites: favourites?.where((favourite) => isShown(favourite.songId)).length ?? 0,
      ratings: ratings?.where((rating) => isShown(rating.songId)).length ?? 0,
      notes: notes?.where((note) => isShown(note.songId)).length ?? 0,
      tagFixes:
          (labelFixes?.where((fix) => isShown(fix.songId)).length ?? 0) +
          (tagFamilyFixes?.where((fix) => isShown(fix.songId)).length ?? 0),
    );
  }
}

/// What came back, as the app shows it.
typedef RestoredCounts = ({int favourites, int ratings, int notes, int tagFixes});

/// What could not come back because its song is not on this phone, per kind, and which songs.
class RestoreSkips {
  const RestoreSkips({
    this.playlistSongs = 0,
    this.favourites = 0,
    this.ratings = 0,
    this.notes = 0,
    this.tagFixes = 0,
    this.plays = 0,
    this.missingSongs = const [],
  });

  final int playlistSongs;
  final int favourites;
  final int ratings;
  final int notes;
  final int tagFixes;
  final int plays;

  /// The backup's songs that something referred to and that were not found, in backup order.
  final List<BackupSongKey> missingSongs;

  bool get isEmpty => missingSongs.isEmpty;
}

/// Turns [document] into a [RestorePlan] with [match]'s song ids, and counts what is skipped.
/// Two backup songs that match one song here give one favourite, one rating and one note (the
/// first).
({RestorePlan plan, RestoreSkips skips}) planRestore(
  BackupDocument document,
  BackupSongMatch match,
) {
  final missing = <int>{};
  int? songIdOf(int song) {
    final id = match.songIds[song];
    if (id == null) missing.add(song);
    return id;
  }

  var playlistSongsSkipped = 0;
  final playlists = document.playlists?.map((playlist) {
    final songIds = <int>[];
    for (final song in playlist.songs) {
      final id = songIdOf(song);
      id == null ? playlistSongsSkipped++ : songIds.add(id);
    }
    return (
      name: playlist.name,
      createdAt: playlist.createdAt,
      updatedAt: playlist.updatedAt,
      songIds: songIds,
      sort: playlist.sort,
    );
  }).toList();

  var favouritesSkipped = 0;
  final favouriteIds = <int>{};
  final favourites = <({int songId, DateTime addedAt})>[];
  for (final favourite in document.favourites ?? const <BackupFavourite>[]) {
    final id = songIdOf(favourite.song);
    if (id == null) {
      favouritesSkipped++;
    } else if (favouriteIds.add(id)) {
      favourites.add((songId: id, addedAt: favourite.addedAt));
    }
  }

  var ratingsSkipped = 0;
  final ratedIds = <int>{};
  final ratings = <({int songId, int stars, DateTime ratedAt})>[];
  for (final rating in document.ratings ?? const <BackupRating>[]) {
    final id = songIdOf(rating.song);
    if (id == null) {
      ratingsSkipped++;
    } else if (ratedIds.add(id)) {
      ratings.add((songId: id, stars: rating.stars, ratedAt: rating.ratedAt));
    }
  }

  var notesSkipped = 0;
  final notedIds = <int>{};
  final notes = <({int songId, String words, DateTime writtenAt})>[];
  for (final note in document.notes ?? const <BackupSongNote>[]) {
    final id = songIdOf(note.song);
    if (id == null) {
      notesSkipped++;
    } else if (notedIds.add(id)) {
      notes.add((songId: id, words: note.words, writtenAt: note.writtenAt));
    }
  }

  var playsSkipped = 0;
  final plays =
      <({int songId, DateTime startedAt, int playedMs, PlayOutcome outcome, String? playKey})>[];
  for (final play in document.playEvents ?? const <BackupPlayEvent>[]) {
    final id = songIdOf(play.song);
    if (id == null) {
      playsSkipped++;
      continue;
    }
    plays.add((
      songId: id,
      startedAt: play.startedAt,
      playedMs: play.playedMs,
      outcome: play.outcome,
      playKey: play.playKey,
    ));
  }

  var fixesSkipped = 0;
  final labelFixes =
      <
        ({int? songId, LabelField field, LabelFixAction action, String? value, DateTime createdAt})
      >[];
  for (final fix in document.labelFixes ?? const <BackupLabelFix>[]) {
    final song = fix.song;
    final id = song == null ? null : songIdOf(song);
    if (song != null && id == null) {
      fixesSkipped++;
      continue;
    }
    labelFixes.add((
      songId: id,
      field: fix.field,
      action: fix.action,
      value: fix.value,
      createdAt: fix.createdAt,
    ));
  }
  final tagFamilyFixes =
      <
        ({int? songId, TagFamily family, LabelFixAction action, String? value, DateTime createdAt})
      >[];
  for (final fix in document.tagFamilyFixes ?? const <BackupTagFamilyFix>[]) {
    final song = fix.song;
    final id = song == null ? null : songIdOf(song);
    if (song != null && id == null) {
      fixesSkipped++;
      continue;
    }
    tagFamilyFixes.add((
      songId: id,
      family: fix.family,
      action: fix.action,
      value: fix.value,
      createdAt: fix.createdAt,
    ));
  }

  // A pick whose song is not here is nothing to tell the user about, so it counts as no skip.
  final chordPicks = <int, ChordModel>{};
  for (final pick in document.chordPicks ?? const <BackupChordPick>[]) {
    final id = match.songIds[pick.song];
    if (id != null) chordPicks.putIfAbsent(id, () => pick.model);
  }

  final lyricShifts = [
    for (final shift in document.lyricShifts ?? const <BackupLyricShift>[])
      if (match.songIds[shift.song] case final id?)
        (
          songId: id,
          songDurationMs: document.songs[shift.song].durationMs,
          timesKey: shift.timesKey,
          shiftMs: shift.shiftMs,
        ),
  ];

  final plan = RestorePlan(
    playlists: playlists,
    favourites: document.favourites == null ? null : favourites,
    ratings: document.ratings == null ? null : ratings,
    notes: document.notes == null ? null : notes,
    plays: document.playEvents == null ? null : plays,
    labelFixes: document.labelFixes == null ? null : labelFixes,
    tagFamilyFixes: document.tagFamilyFixes == null ? null : tagFamilyFixes,
    pinnedLabels: document.pinnedLabels,
    smartPlaylists: document.smartPlaylists,
    ownProgressions: document.ownProgressions,
    chordPicks: document.chordPicks == null ? null : chordPicks,
    lyricShifts: lyricShifts,
  );
  final skips = RestoreSkips(
    playlistSongs: playlistSongsSkipped,
    favourites: favouritesSkipped,
    ratings: ratingsSkipped,
    notes: notesSkipped,
    tagFixes: fixesSkipped,
    plays: playsSkipped,
    missingSongs: [for (final song in missing.toList()..sort()) document.songs[song]],
  );
  return (plan: plan, skips: skips);
}
