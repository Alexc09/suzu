import 'dart:convert';
import 'dart:typed_data';

import '../chords/own_progression.dart';
import '../logic/song_sort.dart';
import '../database/enums.dart';
import '../logic/old_sound_tags.dart';
import '../logic/smart_rules.dart';
import '../../platform/models.dart' show ChordModel;
import 'backup_analysis.dart';
import 'backup_chords.dart';
import 'backup_document.dart';
import 'backup_file_exception.dart';

/// `backup.json` (docs/backup-format.md): the [BackupDocument] as JSON, and back.

/// Marks a file as this app's backup. If the app id ever changes, keep reading this one too.
const String backupFormatId = 'dev.musicplayer.music_player-backup';

/// The format version this app writes and reads. Optional keys are added without a new version;
/// a new version means older apps can't read the file.
const int backupFormatVersion = 1;

Map<String, Object?> backupToJson(BackupDocument document) => {
  'format': backupFormatId,
  'version': backupFormatVersion,
  'createdAt': _time(document.createdAt),
  'appVersion': ?document.appVersion,
  'songs': [for (final song in document.songs) backupSongKeyToJson(song)],
  if (document.playlists case final playlists?)
    'playlists': [
      for (final playlist in playlists)
        {
          'name': playlist.name,
          'createdAt': _time(playlist.createdAt),
          'updatedAt': _time(playlist.updatedAt),
          'songs': playlist.songs,
          if (playlist.sort case final sort?) 'sort': _sortToJson(sort),
        },
    ],
  if (document.favourites case final favourites?)
    'favourites': [
      for (final favourite in favourites)
        {'song': favourite.song, 'addedAt': _time(favourite.addedAt)},
    ],
  if (document.ratings case final ratings?)
    'ratings': [
      for (final rating in ratings)
        {'song': rating.song, 'stars': rating.stars, 'ratedAt': _time(rating.ratedAt)},
    ],
  if (document.notes case final notes?)
    'notes': [
      for (final note in notes)
        {'song': note.song, 'words': note.words, 'writtenAt': _time(note.writtenAt)},
    ],
  if (document.playEvents case final playEvents?)
    'playEvents': [
      for (final play in playEvents)
        {
          'song': play.song,
          'startedAt': _time(play.startedAt),
          'playedMs': play.playedMs,
          'outcome': play.outcome.name,
          'playKey': ?play.playKey,
        },
    ],
  if (document.labelFixes case final fixes?)
    'labelFixes': [
      for (final fix in fixes)
        {
          'song': ?fix.song,
          'field': fix.field.name,
          'action': fix.action.name,
          'value': ?fix.value,
          'createdAt': _time(fix.createdAt),
        },
    ],
  if (document.tagFamilyFixes case final fixes?)
    'tagFamilyFixes': [
      for (final fix in fixes)
        {
          'song': ?fix.song,
          'family': fix.family.name,
          'action': fix.action.name,
          'value': ?fix.value,
          'createdAt': _time(fix.createdAt),
        },
    ],
  if (document.pinnedLabels case final pins?)
    'pinnedLabels': [
      for (final pin in pins) {'kind': pin.kind.name, 'label': pin.label},
    ],
  if (document.smartPlaylists case final smart?)
    'smartPlaylists': [
      for (final playlist in smart)
        {
          'name': playlist.name,
          'createdAt': _time(playlist.createdAt),
          'updatedAt': _time(playlist.updatedAt),
          'rules': smartRulesToJson(playlist.rules),
          if (playlist.sort case final sort?) 'sort': _sortToJson(sort),
        },
    ],
  if (document.ownProgressions case final own?)
    'ownProgressions': [
      for (final progression in own)
        {
          'id': progression.id,
          'name': progression.name,
          'steps': [for (final step in progression.steps) step.toJson()],
          'createdAt': _time(progression.createdAt),
        },
    ],
  if (document.chordPicks case final picks?)
    'chordPicks': [
      for (final pick in picks) {'song': pick.song, 'model': pick.model.name},
    ],
  if (document.lyricShifts case final shifts?)
    'lyricShifts': [
      for (final shift in shifts)
        {'song': shift.song, 'times': shift.timesKey, 'ms': shift.shiftMs},
    ],
  'settings': ?document.settings,
  'soundSettings': ?document.soundSettings,
};

/// Reads `backup.json`'s decoded JSON. Throws [BackupFileException]. An entry with an enum value
/// this version does not know (a newer app's fix kind) is skipped, so newer backups still restore.
/// [analysis] and [chords] come from the zip's other files.
BackupDocument backupFromJson(Object? json, {BackupAnalysis? analysis, BackupChords? chords}) {
  if (json is! Map<String, Object?> || json['format'] != backupFormatId) {
    throw const BackupFileException(BackupFileProblem.notABackup, 'no backup format marker');
  }
  final version = json['version'];
  if (version is! int || version < 1) {
    throw BackupFileException(BackupFileProblem.damaged, 'bad version $version');
  }
  if (version > backupFormatVersion) {
    throw BackupFileException(
      BackupFileProblem.newerVersion,
      'version $version is newer than $backupFormatVersion',
    );
  }
  try {
    return _Reader(json).document(analysis, chords);
  } on _DamagedEntry catch (e) {
    throw BackupFileException(BackupFileProblem.damaged, e.message);
  }
}

/// Ends `analysis.json` and `chords.json` after their songs, which are written in steps.
final Uint8List backupSongListEnd = utf8.encode(']}');

Map<String, Object?> backupSongKeyToJson(BackupSongKey song) => {
  'path': song.path,
  'relativePath': song.relativePath,
  'fileName': song.fileName,
  'title': song.title,
  'artist': song.artist,
  'album': song.album,
  'durationMs': song.durationMs,
};

/// Reads [backupSongKeyToJson]'s map. Throws an [Exception] for a missing or wrong value.
BackupSongKey backupSongKeyFromJson(Map<String, Object?> json) => _Reader._song(json);

Map<String, Object?> _sortToJson(SongSortChoice sort) => {
  'by': sort.key.name,
  'descending': sort.isDescending,
};

String _time(DateTime time) => time.toUtc().toIso8601String();

class _DamagedEntry implements Exception {
  const _DamagedEntry(this.message);
  final String message;
}

class _Reader {
  _Reader(this._json);

  final Map<String, Object?> _json;
  int _songCount = 0;

  BackupDocument document(BackupAnalysis? analysis, BackupChords? chords) {
    final songs = _list('songs', _song) ?? const <BackupSongKey>[];
    _songCount = songs.length;
    final settings = _json['settings'];
    if (settings != null && settings is! Map<String, Object?>) _damaged('settings');
    final soundSettings = _json['soundSettings'];
    if (soundSettings != null && soundSettings is! Map<String, Object?>) _damaged('soundSettings');
    final appVersion = _json['appVersion'];
    return BackupDocument(
      createdAt: _timeOf(_json['createdAt'], 'createdAt'),
      appVersion: appVersion is String ? appVersion : null,
      songs: songs,
      playlists: _list('playlists', _playlist),
      favourites: _list('favourites', _favourite),
      ratings: _list('ratings', _rating),
      notes: _list('notes', _note),
      playEvents: _list('playEvents', _playEvent),
      labelFixes: _list('labelFixes', _labelFix),
      tagFamilyFixes: _tagFamilyFixes(),
      pinnedLabels: _list('pinnedLabels', _pin),
      settings: settings as Map<String, Object?>?,
      soundSettings: soundSettings as Map<String, Object?>?,
      smartPlaylists: _list('smartPlaylists', _smartPlaylist),
      ownProgressions: _list('ownProgressions', _ownProgression),
      analysis: analysis,
      chordPicks: _chordPicks(),
      lyricShifts: _lyricShifts(),
      chords: chords,
    );
  }

  /// Null when the key is missing. Entries [read] answers null for are skipped.
  List<T>? _list<T>(String key, T? Function(Map<String, Object?> entry) read) {
    final value = _json[key];
    if (value == null) return null;
    if (value is! List) _damaged(key);
    return [
      for (final entry in value)
        if (entry is Map<String, Object?>) ?read(entry) else _damaged('$key entry'),
    ];
  }

  /// Only a convenience, so a damaged pick is skipped and never stops a restore.
  List<BackupChordPick>? _chordPicks() => switch (_json['chordPicks']) {
    final List<Object?> picks => [
      for (final pick in picks)
        if (pick case {
          'song': final int song,
          'model': final String name,
        } when song >= 0 && song < _songCount)
          for (final model in ChordModel.values)
            if (model.name == name) BackupChordPick(song: song, model: model),
    ],
    _ => null,
  };

  /// As [_chordPicks]: a damaged one is skipped.
  List<BackupLyricShift>? _lyricShifts() => switch (_json['lyricShifts']) {
    final List<Object?> shifts => [
      for (final shift in shifts)
        if (shift case {
          'song': final int song,
          'times': final String timesKey,
          'ms': final int shiftMs,
        } when song >= 0 && song < _songCount && shiftMs > 0)
          BackupLyricShift(song: song, timesKey: timesKey, shiftMs: shiftMs),
    ],
    _ => null,
  };

  static BackupSongKey _song(Map<String, Object?> e) => BackupSongKey(
    path: _string(e, 'path'),
    relativePath: _string(e, 'relativePath'),
    fileName: _string(e, 'fileName'),
    title: _string(e, 'title'),
    artist: _string(e, 'artist'),
    album: _string(e, 'album'),
    durationMs: _int(e, 'durationMs'),
  );

  BackupPlaylist _playlist(Map<String, Object?> e) {
    final songs = e['songs'];
    if (songs is! List) _damaged('playlist songs');
    return BackupPlaylist(
      name: _string(e, 'name'),
      createdAt: _timeOf(e['createdAt'], 'playlist createdAt'),
      updatedAt: _timeOf(e['updatedAt'], 'playlist updatedAt'),
      songs: [for (final song in songs) _songIndex(song)],
      sort: _sort(e['sort']),
    );
  }

  /// Null for one that only a newer version of the app can read.
  OwnProgression? _ownProgression(Map<String, Object?> e) {
    final id = _string(e, 'id');
    final steps = ownStepsFromJson(e['steps']);
    if (!isOwnProgressionId(id) || steps == null) return null;
    return OwnProgression(
      id: id,
      name: _string(e, 'name'),
      steps: steps,
      createdAt: _timeOf(e['createdAt'], 'own progression createdAt'),
    );
  }

  /// Rules this version does not know are dropped; a smart playlist left with no rule is
  /// skipped (it would hold every song).
  BackupSmartPlaylist? _smartPlaylist(Map<String, Object?> e) {
    final rules = e['rules'];
    if (rules is! List) _damaged('smart playlist rules');
    final known = smartRulesFromJson(rules);
    if (known.isEmpty) return null;
    return BackupSmartPlaylist(
      name: _string(e, 'name'),
      createdAt: _timeOf(e['createdAt'], 'smart playlist createdAt'),
      updatedAt: _timeOf(e['updatedAt'], 'smart playlist updatedAt'),
      rules: known,
      sort: _sort(e['sort']),
    );
  }

  /// A sort this version does not know counts as none, so the playlist itself still restores.
  static SongSortChoice? _sort(Object? sort) => switch (sort) {
    {'by': final String by, 'descending': final bool isDescending} => SongSortChoice.fromSaved(
      by,
      isDescending: isDescending,
    ),
    _ => null,
  };

  BackupFavourite _favourite(Map<String, Object?> e) => BackupFavourite(
    song: _songIndex(e['song']),
    addedAt: _timeOf(e['addedAt'], 'favourite addedAt'),
  );

  BackupRating _rating(Map<String, Object?> e) {
    final stars = _int(e, 'stars');
    if (stars < 1 || stars > 5) _damaged('rating stars $stars');
    return BackupRating(
      song: _songIndex(e['song']),
      stars: stars,
      ratedAt: _timeOf(e['ratedAt'], 'rating ratedAt'),
    );
  }

  /// Null for a note without words: nothing to keep. One longer than the app allows stays whole.
  BackupSongNote? _note(Map<String, Object?> e) {
    final words = _string(e, 'words').trim();
    if (words.isEmpty) return null;
    return BackupSongNote(
      song: _songIndex(e['song']),
      words: words,
      writtenAt: _timeOf(e['writtenAt'], 'note writtenAt'),
    );
  }

  BackupPlayEvent? _playEvent(Map<String, Object?> e) {
    final outcome = _enum(PlayOutcome.values, e['outcome'], 'outcome');
    if (outcome == null) return null;
    final playKey = e['playKey'];
    if (playKey != null && playKey is! String) _damaged('playKey');
    return BackupPlayEvent(
      song: _songIndex(e['song']),
      startedAt: _timeOf(e['startedAt'], 'play startedAt'),
      playedMs: _int(e, 'playedMs'),
      outcome: outcome,
      playKey: playKey as String?,
    );
  }

  BackupLabelFix? _labelFix(Map<String, Object?> e) {
    final field = _enum(LabelField.values, e['field'], 'field');
    final action = _enum(LabelFixAction.values, e['action'], 'action');
    if (field == null || action == null) return null;
    return BackupLabelFix(
      song: e['song'] == null ? null : _songIndex(e['song']),
      field: field,
      action: action,
      value: _optionalString(e, 'value'),
      createdAt: _timeOf(e['createdAt'], 'fix createdAt'),
    );
  }

  /// Null when the backup has neither key's fixes. Old one-mood fixes sit among `labelFixes`.
  List<BackupTagFamilyFix>? _tagFamilyFixes() {
    final oldMoodFixes = _list(
      'labelFixes',
      (e) => e['field'] == oldMoodFieldName ? _moodFixes(e, moodFixesOfOldMoodFix) : null,
    )?.expand((fixes) => fixes).toList();
    final fixes = _list(
      'tagFamilyFixes',
      (e) => e['family'] == oldSoundKindName
          ? _moodFixes(e, moodFixesOfOldSoundFix)
          : [?_tagFamilyFix(e)],
    )?.expand((fixes) => fixes);
    if (fixes == null && (oldMoodFixes == null || oldMoodFixes.isEmpty)) return null;
    return [...?oldMoodFixes, ...?fixes];
  }

  List<BackupTagFamilyFix> _moodFixes(
    Map<String, Object?> e,
    List<MoodFixStep> Function(LabelFixAction action, String? value) moodFixesOf,
  ) {
    final action = _enum(LabelFixAction.values, e['action'], 'action');
    if (action == null) return const [];
    return [
      for (final step in moodFixesOf(action, _optionalString(e, 'value')))
        BackupTagFamilyFix(
          song: e['song'] == null ? null : _songIndex(e['song']),
          family: TagFamily.mood,
          action: step.action,
          value: step.value,
          createdAt: _timeOf(e['createdAt'], 'fix createdAt'),
        ),
    ];
  }

  BackupTagFamilyFix? _tagFamilyFix(Map<String, Object?> e) {
    final family = _enum(TagFamily.values, e['family'], 'family');
    final action = _enum(LabelFixAction.values, e['action'], 'action');
    if (family == null || action == null) return null;
    return BackupTagFamilyFix(
      song: e['song'] == null ? null : _songIndex(e['song']),
      family: family,
      action: action,
      value: _optionalString(e, 'value'),
      createdAt: _timeOf(e['createdAt'], 'fix createdAt'),
    );
  }

  BackupPinnedLabel? _pin(Map<String, Object?> e) {
    if (e['kind'] == oldSoundKindName) {
      final mood = moodOfOldSoundTag(_string(e, 'label'));
      return mood == null ? null : BackupPinnedLabel(kind: LabelKind.mood, label: mood.name);
    }
    final kind = _enum(LabelKind.values, e['kind'], 'kind');
    if (kind == null) return null;
    return BackupPinnedLabel(kind: kind, label: _string(e, 'label'));
  }

  int _songIndex(Object? value) {
    if (value is! int || value < 0 || value >= _songCount) _damaged('song $value');
    return value;
  }

  /// Null for a name this version does not know (skip the entry); damaged when not a string.
  static T? _enum<T extends Enum>(List<T> values, Object? name, String what) {
    if (name is! String) _damaged(what);
    return values.where((value) => value.name == name).firstOrNull;
  }

  static String _string(Map<String, Object?> e, String key) {
    final value = e[key];
    if (value is! String) _damaged(key);
    return value;
  }

  static String? _optionalString(Map<String, Object?> e, String key) {
    final value = e[key];
    if (value != null && value is! String) _damaged(key);
    return value as String?;
  }

  static int _int(Map<String, Object?> e, String key) {
    final value = e[key];
    if (value is! int) _damaged(key);
    return value;
  }

  static DateTime _timeOf(Object? value, String what) {
    final time = value is String ? DateTime.tryParse(value) : null;
    if (time == null) _damaged(what);
    return time;
  }

  static Never _damaged(String what) => throw _DamagedEntry('bad $what');
}
