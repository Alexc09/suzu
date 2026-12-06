import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/features/tag_fixes/family_fix.dart';
import 'package:music_player/features/tag_fixes/family_fix_actions.dart';

import '../../data/test_kit.dart';

void main() {
  final l10n = AppLocalizationsEn();

  group('picks', () {
    test('"Not Party" removes, adding appends, "None" clears', () {
      const current = ['party', 'electronic'];
      expect(tagsAfterPick(current, const RemoveFamilyTag('party')), [
        'electronic',
      ]);
      expect(tagsAfterPick(current, const AddFamilyTag('acoustic')), [
        'party',
        'electronic',
        'acoustic',
      ]);
      expect(tagsAfterPick(current, const ClearFamilyTags()), isEmpty);
    });

    test('the tapped tag is offered first', () {
      expect(removableTags(['piano', 'synth', 'drums'], 'drums'), [
        'drums',
        'piano',
        'synth',
      ]);
      expect(removableTags(['piano', 'synth'], null), ['piano', 'synth']);
    });
  });

  group('wording', () {
    test('choices and snackbars use the designed words', () {
      expect(removeTagText(l10n, TagFamily.sound, 'party'), 'Not Party');
      expect(removeTagText(l10n, TagFamily.instrument, 'violin'), 'No violin');
      expect(
        familyFixDoneText(l10n, TagFamily.sound, const RemoveFamilyTag('party')),
        'Party removed',
      );
      expect(
        familyFixDoneText(l10n, TagFamily.instrument, const AddFamilyTag('violin')),
        'Violin added',
      );
      expect(
        familyFixDoneText(l10n, TagFamily.sound, const ClearFamilyTags()),
        'Sound tags removed',
      );
      expect(
        familyFixDoneText(l10n, TagFamily.instrument, const ClearFamilyTags()),
        'Instrument tags removed',
      );
      expect(familyTagsText(l10n, TagFamily.sound, const []), 'None');
      expect(l10n.tagFamilyFixTitle('sound'), 'Wrong sound tag?');
      expect(l10n.tagFamilyFixTitle('instrument'), 'Wrong instrument?');
    });
  });

  group('saving fixes', () {
    late AppDatabase db;
    late LabelsRepository labels;
    late SongFactsRepository facts;
    late FamilyFixActions actions;
    late int songId;

    setUp(() async {
      db = inMemoryDatabase();
      labels = LabelsRepository(
        db,
        FixedClock(DateTime(2026, 12, 5)).asClock,
        const LabelTuning(),
      );
      facts = SongFactsRepository(
        db,
        const LabelTuning(),
        const SongTagTuning(),
      );
      actions = FamilyFixActions(db, labels);
      songId = (await seedSongs(db, [scannedSong(1)])).single;
      await seedAnalysis(
        db,
        songId,
        embedding: axisEmbedding(0, Random(1)),
        soundParty: 0.9,
        soundElectronic: 0.4,
        instrumentScores: instruments({'piano': 0.8, 'violin': 0.5}),
      );
    });
    tearDown(() => db.close());

    Future<SongFacts> factsOf() async =>
        (await facts.libraryFacts()).factsBySongId[songId]!;

    test('a fix wins, and its Undo brings back the earlier tags', () async {
      expect((await factsOf()).sounds, {SoundTag.party});

      final undo = await actions.apply(songId, TagFamily.sound, [
        'party',
        'electronic',
      ]);
      expect((await factsOf()).sounds, {SoundTag.party, SoundTag.electronic});
      expect((await factsOf()).fixedFamilies, {TagFamily.sound});

      await undo();
      expect((await factsOf()).sounds, {SoundTag.party});
      expect(await labels.tagFamilyFixesForSong(songId), isEmpty);
    });

    test('a second fix replaces the first; Undo puts the first back', () async {
      await actions.apply(songId, TagFamily.instrument, ['piano']);
      final undo = await actions.apply(songId, TagFamily.instrument, const []);
      expect((await factsOf()).instruments, isEmpty);
      await undo();
      expect((await factsOf()).instruments, {InstrumentTag.piano});
    });

    test('"Back to the AI\'s guess" keeps a label page "Not Violin"', () async {
      await labels.addTagFamilyFix(
        TagFamilyFix(
          songId: songId,
          family: TagFamily.instrument,
          action: LabelFixAction.remove,
          value: 'violin',
        ),
      );
      await actions.apply(songId, TagFamily.sound, const []);
      final undoSound = await actions.backToAiGuess(songId, TagFamily.sound);
      expect((await factsOf()).sounds, {SoundTag.party});
      final undoInstruments = await actions.backToAiGuess(
        songId,
        TagFamily.instrument,
      );
      expect((await factsOf()).instruments, {InstrumentTag.piano});
      await undoInstruments();

      await undoSound();
      expect((await factsOf()).sounds, isEmpty);
    });
  });
}
