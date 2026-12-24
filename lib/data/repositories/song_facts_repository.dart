import 'dart:isolate';

import '../config/tuning.dart';
import '../database/app_database.dart';
import '../logic/labels.dart';
import '../logic/song_facts.dart';
import '../logic/long_mix.dart';
import 'labels_repository.dart' show tagFamilyFixOf, userLabelFixOf;

export '../logic/song_facts.dart' show LibraryFacts, SongEnergy, SongFacts, SongTempo;
export '../logic/mood_instrument_tags.dart'
    show FamilyLabelCount, InstrumentTag, SongMood, TagFamilyFix;

/// Every song's tags after the user's fixes (style, vocals, language, moods,
/// tempo, energy, instruments), for the Filter sheet, the Search chips and "Fix similar
/// songs too?". The rules run in a background isolate; for the whole library the rows are read
/// there too.
class SongFactsRepository {
  SongFactsRepository(
    this._db,
    this._labelTuning,
    this._tagTuning, [
    this._longMixTuning = const LongMixTuning(),
  ]);

  final AppDatabase _db;
  final LabelTuning _labelTuning;
  final SongTagTuning _tagTuning;
  final LongMixTuning _longMixTuning;

  /// The library's labels and the facts of every present analysed song.
  Future<LibraryFacts> libraryFacts() => _db.computeWithDatabase(
    computation: _libraryFactsJob(_labelTuning, _tagTuning, _longMixTuning),
    connect: AppDatabase.new,
  );

  /// In a method of its own, so that the job takes only the tunings along to its isolate.
  static Future<LibraryFacts> Function(AppDatabase) _libraryFactsJob(
    LabelTuning labelTuning,
    SongTagTuning tagTuning,
    LongMixTuning longMixTuning,
  ) => (db) async {
    final guesses = await db.analysisQueries.presentTagGuesses();
    final fixes = await db.labelQueries.allFixes();
    final familyFixes = await db.tagFamilyFixQueries.allFixes();
    return computeLibraryFacts(
      guesses,
      [for (final f in fixes) userLabelFixOf(f)],
      labelTuning: labelTuning,
      tagTuning: tagTuning,
      familyFixes: [for (final f in familyFixes) tagFamilyFixOf(f)],
      longMixTuning: longMixTuning,
    );
  };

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

  /// Present songs that are long mixes of many songs (design §1k), analysed or not, after the
  /// user's "Mix or one piece?" answers. Home never builds a row from them or suggests them.
  Future<Set<int>> mixSongIds() async {
    final long = await _db.songQueries.presentSongsLongerThan(
      _longMixTuning.minLength.inMilliseconds,
    );
    if (long.isEmpty) return const {};
    final fixesBySong = <int, List<UserLabelFix>>{};
    for (final fix in await _db.labelQueries.fixesForSongs([for (final s in long) s.id])) {
      (fixesBySong[fix.songId!] ??= []).add(userLabelFixOf(fix));
    }
    return {
      for (final song in long)
        if (LongFileState(
          guess: longFileGuess(
            durationMs: song.durationMs,
            title: song.title,
            fileName: song.fileName,
            tuning: _longMixTuning,
          ),
          userSaysMix: userSaysMix(fixesBySong[song.id] ?? const []),
        ).isMix)
          song.id,
    };
  }

  Future<LibraryFacts> _compute(
    List<SongTagGuesses> guesses,
    List<UserLabelFix> fixes,
    List<TagFamilyFix> familyFixes,
  ) {
    final labelTuning = _labelTuning;
    final tagTuning = _tagTuning;
    final longMixTuning = _longMixTuning;
    return Isolate.run(
      () => computeLibraryFacts(
        guesses,
        fixes,
        labelTuning: labelTuning,
        tagTuning: tagTuning,
        familyFixes: familyFixes,
        longMixTuning: longMixTuning,
      ),
    );
  }
}
