import 'dart:isolate';

import '../config/tuning.dart';
import '../database/app_database.dart';
import '../logic/labels.dart';
import '../logic/song_facts.dart';
import 'labels_repository.dart' show tagFamilyFixOf, userLabelFixOf;

export '../logic/song_facts.dart'
    show LibraryFacts, SongEnergy, SongFacts, SongMood, SongTempo;
export '../logic/sound_instrument_tags.dart'
    show FamilyLabelCount, InstrumentTag, SoundTag, TagFamilyFix;

/// Every song's tags after the user's fixes (style, vocals, language, mood,
/// tempo, energy, Sound, Instruments), for the Filter sheet, the Search chips and "Fix similar
/// songs too?". One query for the tags and one for the fixes; the rules run
/// in a background isolate.
class SongFactsRepository {
  SongFactsRepository(this._db, this._labelTuning, this._tagTuning);

  final AppDatabase _db;
  final LabelTuning _labelTuning;
  final SongTagTuning _tagTuning;

  /// The library's labels and the facts of every present analysed song.
  Future<LibraryFacts> libraryFacts() async {
    final guesses = await _db.analysisQueries.presentTagGuesses();
    final fixes = await _db.labelQueries.allFixes();
    final familyFixes = await _db.tagFamilyFixQueries.allFixes();
    return _compute(
      guesses,
      [for (final f in fixes) userLabelFixOf(f)],
      [for (final f in familyFixes) tagFamilyFixOf(f)],
    );
  }

  /// Facts of [songIds] only; songs without tags or files are left out.
  Future<Map<int, SongFacts>> factsForSongs(Iterable<int> songIds) async {
    final ids = songIds.toSet();
    if (ids.isEmpty) return const {};
    final guesses = await _db.analysisQueries.presentTagGuesses(songIds: ids);
    final fixes = await _db.labelQueries.fixesForSongs(ids);
    final familyFixes = await _db.tagFamilyFixQueries.fixesForSongs(ids);
    final facts = await _compute(
      guesses,
      [for (final f in fixes) userLabelFixOf(f)],
      [for (final f in familyFixes) tagFamilyFixOf(f)],
    );
    return facts.factsBySongId;
  }

  Future<LibraryFacts> _compute(
    List<SongTagGuesses> guesses,
    List<UserLabelFix> fixes,
    List<TagFamilyFix> familyFixes,
  ) {
    final labelTuning = _labelTuning;
    final tagTuning = _tagTuning;
    return Isolate.run(
      () => computeLibraryFacts(
        guesses,
        fixes,
        labelTuning: labelTuning,
        tagTuning: tagTuning,
        familyFixes: familyFixes,
      ),
    );
  }
}
