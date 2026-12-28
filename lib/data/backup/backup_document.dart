import '../chords/own_progression.dart';
import '../logic/song_sort.dart';
import '../database/enums.dart';
import '../logic/smart_rules.dart';
import '../../platform/models.dart' show ChordModel;
import '../settings/effects_store.dart';
import '../sound/own_sounds_codec.dart';
import 'backup_analysis.dart';
import 'backup_chords.dart';

/// What a backup holds (docs/backup-format.md). Songs are listed once in [songs] and referred to
/// by their place in that list, so the same song key is not written for every play.
///
/// A null list (or null [settings]) means the backup has no such key: restoring leaves that part
/// of the app as it is. This is how the format grows by optional keys only.
class BackupDocument {
  const BackupDocument({
    required this.createdAt,
    this.appVersion,
    this.songs = const [],
    this.playlists,
    this.favourites,
    this.ratings,
    this.notes,
    this.playEvents,
    this.labelFixes,
    this.tagFamilyFixes,
    this.pinnedLabels,
    this.settings,
    this.soundSettings,
    this.smartPlaylists,
    this.ownProgressions,
    this.analysis,
    this.chordPicks,
    this.lyricShifts,
    this.chords,
  });

  final DateTime createdAt;

  /// Such as "1.1.0" (backups made before 1.1.0: "1.0.0 (1)"); null when the app could not say.
  final String? appVersion;
  final List<BackupSongKey> songs;
  final List<BackupPlaylist>? playlists;
  final List<BackupFavourite>? favourites;
  final List<BackupRating>? ratings;

  /// What the user wrote on songs. Null in backups made before notes existed: a restore then
  /// leaves the phone's own.
  final List<BackupSongNote>? notes;
  final List<BackupPlayEvent>? playEvents;
  final List<BackupLabelFix>? labelFixes;
  final List<BackupTagFamilyFix>? tagFamilyFixes;

  /// In the user's order.
  final List<BackupPinnedLabel>? pinnedLabels;

  /// The settings file's keys, without the ones kept per phone.
  final Map<String, Object?>? settings;

  /// The sound engine's per-output settings as Kotlin keeps them (`sound_settings.json`). Null
  /// in backups made before they were included: a restore then leaves the sound as it is.
  final Map<String, Object?>? soundSettings;

  /// Smart playlists' names and rules (no songs: their songs are worked out from the rules).
  /// Null in backups made before smart playlists existed: a restore then leaves them as they are.
  final List<BackupSmartPlaylist>? smartPlaylists;

  /// Null in a backup from before the app had them: the phone keeps its own.
  final List<OwnProgression>? ownProgressions;

  /// The AI results of a backup that was read; null when it has none this app can use. Not set on
  /// `BackupService.snapshot`: Undo keeps that in memory and leaves AI results alone.
  final BackupAnalysis? analysis;

  /// The songs for which the user picked Fast or Detailed chords. Null in backups made before they
  /// were included: a restore then leaves them as they are.
  final List<BackupChordPick>? chordPicks;

  /// How far the lyrics of songs with a cut start are moved. Null when there are
  /// none, and in backups from before that.
  final List<BackupLyricShift>? lyricShifts;

  /// The saved chords, with the same rules as [analysis].
  final BackupChords? chords;

  /// A file of Suzu's computer program: song analysis or chords, and no part of the user's own (each
  /// is null, not only empty). Such a file only adds to what the phone has and replaces nothing.
  bool get holdsOnlyResults =>
      (analysis != null || chords != null) &&
      [
        playlists,
        favourites,
        ratings,
        notes,
        playEvents,
        labelFixes,
        tagFamilyFixes,
        pinnedLabels,
        settings,
        soundSettings,
        smartPlaylists,
        ownProgressions,
        chordPicks,
        lyricShifts,
      ].every((part) => part == null);

  /// Tag fixes as the screens count them: song fixes and "hide this label" of both kinds.
  int get tagFixCount => (labelFixes?.length ?? 0) + (tagFamilyFixes?.length ?? 0);

  /// How many of "Your sounds" the app can show from this backup. Null when it says nothing about
  /// them (made before them): a restore then leaves the phone's own.
  int? get ownSoundCount => ownSoundsFromJson(settings?[EffectsStore.ownSoundsKey])?.all.length;
}

/// How a song is found again on another phone: never by database id alone.
class BackupSongKey {
  const BackupSongKey({
    required this.path,
    required this.relativePath,
    required this.fileName,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
  });

  final String path;
  final String relativePath;
  final String fileName;
  final String title;
  final String artist;
  final String album;
  final int durationMs;

  @override
  bool operator ==(Object other) =>
      other is BackupSongKey &&
      other.path == path &&
      other.relativePath == relativePath &&
      other.fileName == fileName &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.durationMs == durationMs;

  @override
  int get hashCode => Object.hash(path, relativePath, fileName, title, artist, album, durationMs);
}

class BackupPlaylist {
  const BackupPlaylist({
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.songs,
    this.sort,
  });

  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Places in [BackupDocument.songs], in playlist order. A song may appear more than once.
  final List<int> songs;

  /// How its page is sorted; null when none was picked, and in backups from before playlists
  /// could be sorted.
  final SongSortChoice? sort;
}

class BackupFavourite {
  const BackupFavourite({required this.song, required this.addedAt});

  final int song;
  final DateTime addedAt;
}

class BackupRating {
  const BackupRating({required this.song, required this.stars, required this.ratedAt});

  final int song;
  final int stars;
  final DateTime ratedAt;
}

class BackupSongNote {
  const BackupSongNote({required this.song, required this.words, required this.writtenAt});

  final int song;
  final String words;
  final DateTime writtenAt;
}

class BackupChordPick {
  const BackupChordPick({required this.song, required this.model});

  final int song;
  final ChordModel model;
}

class BackupLyricShift {
  const BackupLyricShift({required this.song, required this.timesKey, required this.shiftMs});

  final int song;

  /// Which lyrics it is for (`lyricTimesKey`).
  final String timesKey;
  final int shiftMs;
}

class BackupPlayEvent {
  const BackupPlayEvent({
    required this.song,
    required this.startedAt,
    required this.playedMs,
    required this.outcome,
    this.playKey,
  });

  final int song;
  final DateTime startedAt;
  final int playedMs;
  final PlayOutcome outcome;

  /// Null for plays saved before the playback service gave keys.
  final String? playKey;
}

class BackupLabelFix {
  const BackupLabelFix({
    this.song,
    required this.field,
    required this.action,
    this.value,
    required this.createdAt,
  });

  /// Null for a library-wide fix ("Hide this label").
  final int? song;
  final LabelField field;
  final LabelFixAction action;
  final String? value;
  final DateTime createdAt;
}

class BackupTagFamilyFix {
  const BackupTagFamilyFix({
    this.song,
    required this.family,
    required this.action,
    this.value,
    required this.createdAt,
  });

  final int? song;
  final TagFamily family;
  final LabelFixAction action;
  final String? value;
  final DateTime createdAt;
}

class BackupPinnedLabel {
  const BackupPinnedLabel({required this.kind, required this.label});

  final LabelKind kind;
  final String label;
}

class BackupSmartPlaylist {
  const BackupSmartPlaylist({
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.rules,
    this.sort,
  });

  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<SmartRule> rules;

  /// See [BackupPlaylist.sort].
  final SongSortChoice? sort;
}
