import 'package:drift/drift.dart';

import '../../platform/models.dart' show ChordModel;
import 'enums.dart';

/// Songs found by the library scan. Ids stay stable across rescans
/// (see `planLibrarySync` for how a file finds its row).
@TableIndex(name: 'songs_media_store_id', columns: {#mediaStoreId})
@TableIndex(name: 'songs_file_name', columns: {#fileName})
class Songs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mediaStoreId => integer()();
  TextColumn get path => text()();

  /// From the storage root, e.g. `Music/K-Pop/`.
  TextColumn get relativePath => text()();
  TextColumn get fileName => text()();
  TextColumn get title => text()();
  TextColumn get artist => text()();
  TextColumn get album => text()();
  TextColumn get albumArtist => text()();
  IntColumn get albumId => integer()();
  TextColumn get genre => text().nullable()();

  /// Disc × 1000 + track, as Android gives it (`track_number.dart`).
  IntColumn get trackNumber => integer().nullable()();
  IntColumn get year => integer().nullable()();
  IntColumn get durationMs => integer()();
  IntColumn get sizeBytes => integer()();
  TextColumn get mimeType => text()();
  IntColumn get dateAddedSec => integer()();
  IntColumn get dateModifiedSec => integer()();

  /// True when the file was not found by the last scan. The row is kept so
  /// play counts, playlists and fixes come back if the file returns.
  BoolColumn get isMissing => boolean().withDefault(const Constant(false))();

  /// Android's length of the file, where it is only a guess and [durationMs] is the one Suzu
  /// measured (`guessedLengthOf`). A scan compares Android's next length with it. Null in all other
  /// rows: Android's length is [durationMs] then, or the file has none.
  IntColumn get guessedDurationMs => integer().nullable()();
}

/// Folders the user picked in the folder picker.
class MusicFolders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  TextColumn get relativePath => text()();
  DateTimeColumn get addedAt => dateTime()();
}

/// One row per analysed song. `source` says where the tags came from.
@DataClassName('SongAnalysisRow')
class SongAnalysis extends Table {
  IntColumn get songId => integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  TextColumn get source => textEnum<AnalysisSource>()();

  // Top 3 style guesses, best first ("Pop---K-pop" style Discogs labels).
  TextColumn get style1 => text().nullable()();
  RealColumn get style1Score => real().nullable()();
  TextColumn get style2 => text().nullable()();
  RealColumn get style2Score => real().nullable()();
  TextColumn get style3 => text().nullable()();
  RealColumn get style3Score => real().nullable()();

  BoolColumn get hasVocals => boolean()();

  /// Probability that the song has singing (0–1).
  RealColumn get voiceProbability => real()();

  /// Whisper language code (`ja`, `ko` …); null for instrumentals.
  TextColumn get languageCode => text().nullable()();
  RealColumn get languageProbability => real().nullable()();
  RealColumn get bpm => real().nullable()();
  RealColumn get bpmConfidence => real().nullable()();

  /// For example `Eb major`.
  TextColumn get musicalKey => text().nullable()();
  RealColumn get keyStrength => real().nullable()();

  /// For `phone` rows: the version of the phone's language detector that worked out the language
  /// (0 = not worked out yet). A newer detector fills it in again without redoing the tags.
  /// Unused for `imported` rows.
  IntColumn get languageVersion => integer().withDefault(const Constant(0))();

  /// The same for BPM and key.
  IntColumn get tempoKeyVersion => integer().withDefault(const Constant(0))();

  /// EBU R128 integrated loudness in LUFS, measured on the phone for loudness levelling; null when
  /// not measured yet or silent. Measured for `imported` rows too (the computer's tagger never
  /// measured it).
  RealColumn get loudnessLufs => real().nullable()();

  /// The version of the phone's loudness meter that measured [loudnessLufs] (0 = not measured
  /// yet), for both sources. A newer meter measures the songs again.
  IntColumn get loudnessVersion => integer().withDefault(const Constant(0))();
  RealColumn get danceability => real()();
  RealColumn get moodHappy => real()();
  RealColumn get moodSad => real()();
  RealColumn get moodRelaxed => real()();
  RealColumn get moodAggressive => real()();

  /// Raw scores (0–1), kept so the rules can be retuned later. Party and Acoustic are moods
  /// (`mood_instrument_tags.dart`); they were "sound" tags before schema v7, hence the names.
  /// Electronic is kept but not shown. Null when the tags file had none.
  RealColumn get soundParty => real().nullable()();
  RealColumn get soundAcoustic => real().nullable()();
  RealColumn get soundElectronic => real().nullable()();

  /// All 40 Jamendo instrument scores as a JSON object
  /// (`{"piano": 0.971, …}`); null when the tags file had none.
  TextColumn get instrumentScoresJson => text().nullable()();

  /// 1,280 little-endian float32 values (see `embedding_codec.dart`).
  BlobColumn get embedding => blob()();
  DateTimeColumn get analysedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {songId};
}

/// The user's own corrections. They always win over the AI and are never
/// overwritten by a new analysis. `songId` is null for library-wide fixes
/// (hide a label everywhere).
@TableIndex(name: 'label_fixes_song', columns: {#songId})
@DataClassName('LabelFix')
class LabelFixes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get songId =>
      integer().nullable().references(Songs, #id, onDelete: KeyAction.cascade)();
  TextColumn get field => textEnum<LabelField>()();
  TextColumn get action => textEnum<LabelFixAction>()();

  /// The label the fix is about ("Pop---K-pop", "ko", "instrumental" …).
  /// Null only for `LabelFixAction.clear`.
  TextColumn get value => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

/// The user's fixes of Mood and Instrument tags ("Not Party", "No
/// violin", adding a missing one). Same rules as `label_fixes`: they always
/// win over the AI; `songId` is null only for "Hide this label".
@TableIndex(name: 'tag_family_fixes_song', columns: {#songId})
@DataClassName('TagFamilyFixRow')
class TagFamilyFixes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get songId =>
      integer().nullable().references(Songs, #id, onDelete: KeyAction.cascade)();
  TextColumn get family => textEnum<TagFamily>()();
  TextColumn get action => textEnum<LabelFixAction>()();

  /// The tag's name (`party`, `violin` …). For `LabelFixAction.clear` it is null, or the part of
  /// the moods to clear (`MoodPart`).
  TextColumn get value => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

class Playlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  /// How its page is sorted (`SongSortKey.name`) and which way; null until the user picks one.
  TextColumn get sortKey => text().nullable()();
  BoolColumn get isSortDescending => boolean().nullable()();
}

/// Ordered songs of a playlist. A song may appear more than once.
@TableIndex(name: 'playlist_songs_order', columns: {#playlistId, #position})
class PlaylistSongs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playlistId => integer().references(Playlists, #id, onDelete: KeyAction.cascade)();
  IntColumn get songId => integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
}

/// Every song that finished or was skipped. Whether it counts as a play is decided when read
/// (`plays` in tuning.json), so changing the rule changes the stats of past listening too.
@TableIndex(name: 'play_events_started', columns: {#startedAt})
@TableIndex(name: 'play_events_song', columns: {#songId})
@TableIndex(name: 'play_events_play_key', columns: {#playKey}, unique: true)
class PlayEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get songId => integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get playedMs => integer()();
  TextColumn get outcome => textEnum<PlayOutcome>()();

  /// The playback service's key for this play (schema v4), so a play taken twice from its
  /// inbox is saved once. Null for rows from before v4.
  TextColumn get playKey => text().nullable()();
}

@DataClassName('Favourite')
class Favourites extends Table {
  IntColumn get songId => integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get addedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {songId};
}

class Ratings extends Table {
  IntColumn get songId => integer().references(Songs, #id, onDelete: KeyAction.cascade)();

  /// 1–5 stars. (drift's documented check pattern refers to the column.)
  // ignore: recursive_getters
  IntColumn get stars => integer().check(stars.isBetweenValues(1, 5))();
  DateTimeColumn get ratedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {songId};
}

/// The user's own words about a song (schema v16), one note per song. Private: only this phone and
/// the user's backups have them.
class SongNotes extends Table {
  IntColumn get songId => integer().references(Songs, #id, onDelete: KeyAction.cascade)();

  /// At most `maxNoteLength` characters (`song_notes_repository.dart`).
  TextColumn get words => text()();

  /// When the note was first written; a change keeps it.
  DateTimeColumn get writtenAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {songId};
}

/// Labels pinned to the Styles tab, in the user's order.
class PinnedLabels extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => textEnum<LabelKind>()();
  TextColumn get label => text()();
  IntColumn get position => integer()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {kind, label},
  ];
}

/// Smart playlists (schema v6): a name and rules; the songs are worked out when read
/// (`lib/data/logic/smart_rule_matching.dart`). Rules are always read and written whole, so they
/// are one JSON column (`smartRulesToJsonText`). The Playlists tab shows them in creation order.
@DataClassName('SmartPlaylistRow')
class SmartPlaylists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get rulesJson => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  /// How its page is sorted (`SongSortKey.name`) and which way; null until the user picks one.
  TextColumn get sortKey => text().nullable()();
  BoolColumn get isSortDescending => boolean().nullable()();
}

/// The chords of a song (schema v9), worked out on the phone when the user asks. One row for each
/// song and model, so both results can be kept.
@DataClassName('SongChordsRow')
class SongChordResults extends Table {
  IntColumn get songId => integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  TextColumn get model => textEnum<ChordModel>()();

  /// Which version of the model made it (`chordModelVersions`): a better one analyses again.
  IntColumn get modelVersion => integer()();

  /// How long the song was then. A trimmed song has another length, so its chords no longer fit.
  IntColumn get songDurationMs => integer()();

  /// Always read and written whole (`songChordsToJsonText`).
  TextColumn get chordsJson => text()();
  DateTimeColumn get analysedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {songId, model};
}

/// The songs for which the user picked Fast or Detailed (schema v10). Every other song follows the
/// setting.
@DataClassName('SongChordPickRow')
class SongChordPicks extends Table {
  IntColumn get songId => integer().references(Songs, #id, onDelete: KeyAction.cascade)();
  TextColumn get model => textEnum<ChordModel>()();

  @override
  Set<Column<Object>> get primaryKey => {songId};
}

/// How much was cut off the start of songs with timed lyrics (schema v15). The lyrics in a file keep
/// the uncut song's times, so the app moves them (`lib/data/lyrics/lyric_shifts.dart`).
@DataClassName('SongLyricShiftRow')
class SongLyricShifts extends Table {
  IntColumn get songId => integer().references(Songs, #id, onDelete: KeyAction.cascade)();

  /// The lyrics it is for, by their times (`lyricTimesKey`): other lyrics are not moved.
  TextColumn get timesKey => text()();
  IntColumn get shiftMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => {songId, timesKey};
}

/// The named progressions of saved chords (schema v11), worked out from them in the background so a
/// whole library can be filtered by them. Never in a backup. A row belongs to one row of
/// [SongChordResults] and goes with it: new chords of the same model delete it, too.
@DataClassName('SongProgressionsRow')
class SongProgressionResults extends Table {
  IntColumn get songId => integer()();
  TextColumn get model => textEnum<ChordModel>()();

  /// What the names were worked out with (`progressionRulesKey`). Another key: work them out again.
  TextColumn get rulesKey => text()();

  /// The names' ids as a JSON list; null when no chords were detected in the song or
  /// they can't be worked through.
  TextColumn get namesJson => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {songId, model};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (song_id, model) REFERENCES song_chord_results (song_id, model) ON DELETE CASCADE',
  ];
}

/// The chord progressions the user made (schema v14; `lib/data/chords/own_progression.dart`).
@DataClassName('OwnProgressionRow')
class OwnProgressions extends Table {
  /// "own-…": rules, filters and [SongProgressionResults] hold it.
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Always read and written whole (`ownStepsToJsonText`).
  TextColumn get stepsJson => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
