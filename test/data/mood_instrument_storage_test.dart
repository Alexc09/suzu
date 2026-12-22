import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/mood_instrument_tags.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/data/saved_tags/saved_tags_format.dart';
import 'package:music_player/data/saved_tags/saved_tags_importer.dart';

import 'saved_tags_test.dart' show savedTagsFile, songEntry;
import 'test_kit.dart';

/// A made-up song entry with Party, Acoustic, Electronic and Instrument scores.
Map<String, Object?> taggedEntry(String fileName) =>
    songEntry('Test/', fileName)
      ..['party'] = 0.99
      ..['acoustic'] = 0.024
      ..['electronic'] = 0.868
      ..['instruments'] = instruments({'piano': 0.971, 'electricguitar': 0.4});

void main() {
  group('format', () {
    test('reads the four optional keys', () {
      final song = parseSavedTags(
        savedTagsFile([taggedEntry('a.mp3')]),
      ).songs.single;
      expect(song.party, 0.99);
      expect(song.acoustic, 0.024);
      expect(song.electronic, 0.868);
      expect(song.instrumentScores, hasLength(40));
      expect(song.instrumentScores!['piano'], 0.971);
    });

    test('an older entry without them reads as no scores', () {
      final song = parseSavedTags(
        savedTagsFile([songEntry('', 'a.mp3')]),
      ).songs.single;
      expect(song.party, isNull);
      expect(song.instrumentScores, isNull);
    });

    test('a non-number score skips the entry', () {
      final parsed = parseSavedTags(
        savedTagsFile([
          taggedEntry('a.mp3')..['party'] = 'high',
          taggedEntry('b.mp3')..['instruments'] = {'piano': 'loud'},
          taggedEntry('c.mp3'),
        ]),
      );
      expect(parsed.songs.map((s) => s.fileName), ['c.mp3']);
      expect(parsed.invalidSongReasons, hasLength(2));
    });
  });

  group('import, fixes and facts', () {
    late AppDatabase db;
    late LabelsRepository labels;
    late SongFactsRepository facts;
    late List<int> ids;

    setUp(() async {
      db = inMemoryDatabase();
      final clock = FixedClock(DateTime(2026, 12, 4));
      labels = LabelsRepository(db, clock.asClock, const LabelTuning());
      facts = SongFactsRepository(
        db,
        const LabelTuning(),
        const SongTagTuning(),
      );
      ids = await seedSongs(db, [
        scannedSong(1, fileName: 'new.mp3'),
        scannedSong(2, fileName: 'old.mp3'),
      ]);
      await SavedTagsImporter(db, clock.asClock).importBytes(utf8.encode(
        savedTagsFile([
          taggedEntry('new.mp3'),
          songEntry('Test/', 'old.mp3'), // No Party, Acoustic, Electronic or Instrument keys.
        ])));
    });

    tearDown(() => db.close());

    test('the raw scores are stored, Electronic too (it is measured, not shown)', () async {
      final row = await db.analysisQueries.analysisFor(ids[0]);
      expect(row!.soundParty, 0.99);
      expect(row.soundAcoustic, 0.024);
      expect(row.soundElectronic, 0.868);
      final stored = decodeInstrumentScores(row.instrumentScoresJson);
      expect(stored, hasLength(40));
      expect(stored['piano'], 0.971);
      final old = await db.analysisQueries.analysisFor(ids[1]);
      expect(old!.soundParty, isNull);
      expect(old.instrumentScoresJson, isNull);
    });

    test('labels and facts show the tags; the old song has no Party and no instruments', () async {
      final library = await labels.libraryLabels();
      expect(library.families.moodsBySongId[ids[0]], contains(SongMood.party));
      expect(library.families.instrumentsBySongId, {
        ids[0]: {InstrumentTag.piano, InstrumentTag.guitar},
      });
      final byId = await facts.factsForSongs(ids);
      expect(byId[ids[1]]!.moods, isNot(contains(SongMood.party)));
      expect(byId[ids[1]]!.instruments, isEmpty);
    });

    test('a saved fix wins over the AI and survives a new import', () async {
      await labels.addTagFamilyFix(
        TagFamilyFix(
          songId: ids[0],
          family: TagFamily.mood,
          action: LabelFixAction.remove,
          value: SongMood.party.name,
        ),
      );
      await labels.addTagFamilyFix(
        TagFamilyFix(
          songId: ids[1],
          family: TagFamily.instrument,
          action: LabelFixAction.set,
          value: InstrumentTag.violin.name,
        ),
      );
      await SavedTagsImporter(
        db,
        FixedClock(DateTime(2026, 12, 5)).asClock,
      ).importBytes(utf8.encode(savedTagsFile([taggedEntry('new.mp3')])));

      final byId = (await facts.libraryFacts()).factsBySongId;
      expect(byId[ids[0]]!.moods, isNot(contains(SongMood.party)));
      expect(byId[ids[0]]!.fixedFamilies, {TagFamily.mood});
      expect(byId[ids[1]]!.instruments, {InstrumentTag.violin});
      expect(await labels.tagFamilyFixesForSong(ids[0]), hasLength(1));
    });

    test('the same fix twice is kept once; it can be undone', () async {
      final fix = TagFamilyFix(
        songId: ids[0],
        family: TagFamily.instrument,
        action: LabelFixAction.remove,
        value: InstrumentTag.piano.name,
      );
      await labels.addTagFamilyFix(fix);
      final fixId = await labels.addTagFamilyFix(fix);
      expect(await labels.allTagFamilyFixes(), hasLength(1));
      await labels.removeTagFamilyFix(fixId);
      final library = await labels.libraryLabels();
      expect(library.songIdsWithInstrument(InstrumentTag.piano), [ids[0]]);
    });

    test('a fix with an unknown tag or a wrong song id is refused', () {
      expect(
        () => labels.addTagFamilyFix(
          TagFamilyFix(
            songId: ids[0],
            family: TagFamily.mood,
            action: LabelFixAction.set,
            value: 'violin',
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => labels.addTagFamilyFix(
          const TagFamilyFix(
            songId: null,
            family: TagFamily.mood,
            action: LabelFixAction.remove,
            value: 'party',
          ),
        ),
        throwsArgumentError,
      );
    });
  });
}
