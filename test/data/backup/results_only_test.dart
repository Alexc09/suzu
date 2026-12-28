import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_analysis.dart';
import 'package:music_player/data/backup/backup_chords.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/chords/own_progression.dart';

import '../test_kit.dart';
import 'backup_test_kit.dart';

final _madeAt = DateTime.utc(2026, 12, 5, 20, 30);
const _analysis = BackupAnalysis([]);
const _chords = BackupChords([]);

/// Which files count as results from the computer (`BackupDocument.holdsOnlyResults`).
void main() {
  test('song analysis, chords, or both and nothing else are results', () {
    for (final document in [
      BackupDocument(createdAt: _madeAt, analysis: _analysis),
      BackupDocument(createdAt: _madeAt, chords: _chords),
      BackupDocument(createdAt: _madeAt, analysis: _analysis, chords: _chords),
    ]) {
      expect(document.holdsOnlyResults, isTrue);
    }
    expect(BackupDocument(createdAt: _madeAt).holdsOnlyResults, isFalse, reason: 'holds nothing');
  });

  // Empty on purpose: a restore of an empty list still replaces what the phone has.
  final withOnePart = <String, BackupDocument>{
    'playlists': _results(playlists: const []),
    'favourites': _results(favourites: const []),
    'ratings': _results(ratings: const []),
    'notes': _results(notes: const []),
    'playEvents': _results(playEvents: const []),
    'labelFixes': _results(labelFixes: const []),
    'tagFamilyFixes': _results(tagFamilyFixes: const []),
    'pinnedLabels': _results(pinnedLabels: const []),
    'settings': _results(settings: const {}),
    'soundSettings': _results(soundSettings: const {}),
    'smartPlaylists': _results(smartPlaylists: const []),
    'ownProgressions': _results(ownProgressions: const []),
    'chordPicks': _results(chordPicks: const []),
    'lyricShifts': _results(lyricShifts: const []),
  };
  for (final MapEntry(key: part, value: document) in withOnePart.entries) {
    test('results with $part are a backup', () => expect(document.holdsOnlyResults, isFalse));
  }

  test(
    'a backup of the app is never taken for results, also when the user has made nothing',
    () async {
      final phone = BackupPhone();
      addTearDown(phone.close);
      final [songId] = await seedSongs(phone.db, [scannedSong(1)]);
      await phone.db.into(phone.db.songAnalysis).insert(fullResult(songId));
      await phone.pickFolder();
      final saved = (await phone.service.backUpNow()).written;
      final document = await phone.service.read(phone.savedBytes(saved.fileName));
      expect(document.analysis, isNotNull);
      expect(document.holdsOnlyResults, isFalse);
    },
  );
}

BackupDocument _results({
  List<BackupPlaylist>? playlists,
  List<BackupFavourite>? favourites,
  List<BackupRating>? ratings,
  List<BackupSongNote>? notes,
  List<BackupPlayEvent>? playEvents,
  List<BackupLabelFix>? labelFixes,
  List<BackupTagFamilyFix>? tagFamilyFixes,
  List<BackupPinnedLabel>? pinnedLabels,
  Map<String, Object?>? settings,
  Map<String, Object?>? soundSettings,
  List<BackupSmartPlaylist>? smartPlaylists,
  List<OwnProgression>? ownProgressions,
  List<BackupChordPick>? chordPicks,
  List<BackupLyricShift>? lyricShifts,
}) => BackupDocument(
  createdAt: _madeAt,
  playlists: playlists,
  favourites: favourites,
  ratings: ratings,
  notes: notes,
  playEvents: playEvents,
  labelFixes: labelFixes,
  tagFamilyFixes: tagFamilyFixes,
  pinnedLabels: pinnedLabels,
  settings: settings,
  soundSettings: soundSettings,
  smartPlaylists: smartPlaylists,
  ownProgressions: ownProgressions,
  chordPicks: chordPicks,
  lyricShifts: lyricShifts,
  analysis: _analysis,
  chords: _chords,
);
