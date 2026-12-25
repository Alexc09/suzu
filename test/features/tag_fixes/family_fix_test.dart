import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/features/tag_fixes/family_fix.dart';
import 'package:music_player/features/tag_fixes/family_fix_actions.dart';

import '../../data/test_kit.dart';

void main() {
  final l10n = AppLocalizationsEn();

  group('picks', () {
    test('"No piano" removes, adding appends, "None" clears', () {
      const current = ['piano', 'synth'];
      expect(tagsAfterPick(current, const RemoveFamilyTag('piano')), ['synth']);
      expect(tagsAfterPick(current, const AddFamilyTag('violin')), ['piano', 'synth', 'violin']);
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
      expect(
        familyFixDoneText(l10n, TagFamily.instrument, const RemoveFamilyTag('violin')),
        'Violin removed',
      );
      expect(
        familyFixDoneText(l10n, TagFamily.instrument, const AddFamilyTag('violin')),
        'Violin added',
      );
      expect(
        familyFixDoneText(l10n, TagFamily.instrument, const ClearFamilyTags()),
        'Instrument tags removed',
      );
      expect(moodFixDoneText(l10n, const ['sad', 'acoustic']), 'Mood set to Sad · Acoustic');
      expect(moodFixDoneText(l10n, const []), 'Mood tags removed');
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
        moodHappy: 0.8,
        soundParty: 0.9,
        instrumentScores: instruments({'piano': 0.8, 'violin': 0.5}),
      );
    });
    tearDown(() => db.close());

    Future<SongFacts> factsOf() async =>
        (await facts.libraryFacts()).factsBySongId[songId]!;

    test('a fix wins, and its Undo brings back the earlier tags', () async {
      expect((await factsOf()).moods, {SongMood.happy, SongMood.party});

      final undo = await actions.apply(songId, TagFamily.mood, [
        'sad',
        'acoustic',
      ]);
      expect((await factsOf()).moods, {SongMood.sad, SongMood.acoustic});
      expect((await factsOf()).fixedFamilies, {TagFamily.mood});

      await undo();
      expect((await factsOf()).moods, {SongMood.happy, SongMood.party});
      expect(await labels.tagFamilyFixesForSong(songId), isEmpty);
    });

    test('moods equal to the AI\'s are not kept as a fix, and take the old one away', () async {
      await actions.apply(songId, TagFamily.mood, ['sad']);
      final undo = await actions.apply(
        songId,
        TagFamily.mood,
        ['party', 'happy'],
        aiTags: ['happy', 'party'],
      );
      expect(await labels.tagFamilyFixesForSong(songId), isEmpty);
      await undo();
      expect((await factsOf()).moods, {SongMood.sad});
    });

    test('"Back to the AI\'s guess" also takes "Not Party" from a label page away', () async {
      await labels.addTagFamilyFix(
        TagFamilyFix(
          songId: songId,
          family: TagFamily.mood,
          action: LabelFixAction.remove,
          value: 'party',
        ),
      );
      expect((await factsOf()).moods, {SongMood.happy});
      await actions.backToAiGuess(songId, TagFamily.mood);
      expect((await factsOf()).moods, {SongMood.happy, SongMood.party});
    });

    group('Undo of "Back to the AI\'s guess"', () {
      test('brings back the same fixes in the same order', () async {
        await actions.apply(songId, TagFamily.mood, ['sad', 'acoustic']);
        final before = await labels.tagFamilyFixesForSong(songId);
        final undo = await actions.backToAiGuess(songId, TagFamily.mood);
        expect(await labels.tagFamilyFixesForSong(songId), isEmpty);
        await undo!();
        expect(await labels.tagFamilyFixesForSong(songId), before);
      });

      test('leaves a family alone that was fixed anew since', () async {
        await actions.apply(songId, TagFamily.mood, ['sad']);
        final undo = await actions.backToAiGuess(songId, TagFamily.mood);
        await actions.apply(songId, TagFamily.mood, ['acoustic']);
        final fixedAnew = await labels.tagFamilyFixesForSong(songId);
        await undo!();
        expect(await labels.tagFamilyFixesForSong(songId), fixedAnew);
      });

      test('works with a "Not Violin" that stayed, and a new fix of the other family', () async {
        await actions.apply(songId, TagFamily.instrument, ['guitar']);
        await labels.addTagFamilyFix(
          TagFamilyFix(
            songId: songId,
            family: TagFamily.instrument,
            action: LabelFixAction.remove,
            value: 'violin',
          ),
        );
        final before = await labels.tagFamilyFixesForSong(songId);
        final undo = await actions.backToAiGuess(songId, TagFamily.instrument);
        expect(await labels.tagFamilyFixesForSong(songId), [before.last]);
        await actions.apply(songId, TagFamily.mood, ['sad']);
        await undo!();
        expect(
          (await labels.tagFamilyFixesForSong(songId)).take(before.length),
          before,
        );
      });

      test('a second fast tap has none, the first one still has', () async {
        await actions.apply(songId, TagFamily.mood, ['sad']);
        final undos = await Future.wait([
          actions.backToAiGuess(songId, TagFamily.mood),
          actions.backToAiGuess(songId, TagFamily.mood),
        ]);
        expect(undos.nonNulls, hasLength(1));
        await undos.nonNulls.single();
        expect((await factsOf()).moods, {SongMood.sad});
      });
    });

    test('a second fix replaces the first; Undo puts the first back', () async {
      await actions.apply(songId, TagFamily.instrument, ['piano']);
      final undo = await actions.apply(songId, TagFamily.instrument, const []);
      expect((await factsOf()).instruments, isEmpty);
      await undo();
      expect((await factsOf()).instruments, {InstrumentTag.piano});
    });

    test('the open sheet follows fixes change after change, not only the first', () async {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(DateTime(2026, 12, 5)).asClock),
        ],
      );
      addTearDown(container.dispose);
      final provider = familyFixDataProvider((songId: songId, family: TagFamily.mood));
      container.listen(provider, (_, _) {});
      Future<List<String>> sheetTags() async => (await container.read(provider.future)).view.tags;
      Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));
      expect(await sheetTags(), unorderedEquals(['happy', 'party']));

      final undo = await actions.apply(songId, TagFamily.mood, ['sad']);
      await settle();
      expect(await sheetTags(), ['sad']);
      await undo();
      await settle();
      expect(await sheetTags(), unorderedEquals(['happy', 'party']));
      await actions.apply(songId, TagFamily.mood, ['acoustic']);
      await settle();
      expect(await sheetTags(), ['acoustic']);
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
      await actions.apply(songId, TagFamily.mood, const []);
      final undoMoods = await actions.backToAiGuess(songId, TagFamily.mood);
      expect((await factsOf()).moods, {SongMood.happy, SongMood.party});
      final undoInstruments = await actions.backToAiGuess(
        songId,
        TagFamily.instrument,
      );
      expect((await factsOf()).instruments, {InstrumentTag.piano});
      expect(undoInstruments, isNull, reason: 'nothing was taken away');
      await undoMoods!();
      expect((await factsOf()).moods, isEmpty);
    });
  });
}
