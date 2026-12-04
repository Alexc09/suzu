import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/sound_mixes.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/data/settings/default_pins.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_store.dart';

import 'test_kit.dart';

void main() {
  group('pure rules', () {
    const tagTuning = SongTagTuning();

    test('energy uses the architecture formula, and mixes share it', () {
      const info = MixSongInfo(
          songId: 1,
          fileName: 'a.mp3',
          durationMs: 1,
          danceability: 0.9,
          moodHappy: 0.6,
          moodRelaxed: 0.3,
          moodAggressive: 0.3);
      expect(songEnergy(
              danceability: 0.9,
              moodHappy: 0.6,
              moodAggressive: 0.3,
              moodRelaxed: 0.3),
          closeTo(0.5, 1e-9));
      expect(info.energy, closeTo(0.5, 1e-9));
      expect(energyWordOf(-0.01, tagTuning), SongEnergy.calm);
      expect(energyWordOf(0.25, tagTuning), SongEnergy.steady);
      expect(energyWordOf(0.26, tagTuning), SongEnergy.energetic);
      expect(tempoOf(89, tagTuning), SongTempo.slow);
      expect(tempoOf(90, tagTuning), SongTempo.medium);
      expect(tempoOf(130, tagTuning), SongTempo.fast);
    });
  });

  group('repository', () {
    late AppDatabase db;
    late List<int> ids;
    late SongFactsRepository repo;

    setUp(() async {
      db = inMemoryDatabase();
      ids = await seedSongs(db, [for (var i = 1; i <= 4; i++) scannedSong(i)]);
      final random = Random(3);
      await seedAnalysis(db, ids[0],
          embedding: axisEmbedding(0, random),
          styles: const [('Pop---K-pop', 0.6), ('Rock---Indie', 0.05)],
          moodRelaxed: 0.9,
          moodHappy: 0.2,
          bpm: 128.4);
      await seedAnalysis(db, ids[1],
          embedding: axisEmbedding(0, random),
          hasVocals: false,
          languageCode: 'ja',
          danceability: 0.9,
          moodHappy: 0.8,
          moodRelaxed: 0.1,
          moodAggressive: 0.6);
      await seedAnalysis(db, ids[2], embedding: axisEmbedding(1, random));
      await markMissing(db, [ids[2]]);
      final container = dataTestContainer(db);
      addTearDown(container.dispose);
      repo = container.read(songFactsRepositoryProvider);
    });
    tearDown(() => db.close());

    Future<void> fix(int songId, LabelField field, LabelFixAction action,
            [String? value]) =>
        db.into(db.labelFixes).insert(LabelFixesCompanion.insert(
            songId: Value(songId),
            field: field,
            action: action,
            value: Value(value),
            createdAt: DateTime(2026)));

    test('AI facts with the label rules, present songs only', () async {
      final facts = (await repo.libraryFacts()).factsBySongId;
      expect(facts.keys, [ids[0], ids[1]]);
      final first = facts[ids[0]]!;
      expect(first.styles, {'Pop---K-pop'});
      expect(first.hasVocals, isTrue);
      expect(first.languageCode, 'ko');
      expect(first.mood, SongMood.relaxed);
      expect(first.bpm, 128);
      expect(first.tempo, SongTempo.medium);
      expect(first.energyWord, SongEnergy.calm);
      expect(first.aiTopStyle, 'Pop---K-pop');
      expect(first.fixedFields, isEmpty);
      final second = facts[ids[1]]!;
      expect(second.hasVocals, isFalse);
      expect(second.languageCode, isNull);
      expect(second.aiLanguageCode, 'ja');
      expect(second.mood, SongMood.happy);
      expect(second.bpm, isNull);
      expect(second.energyWord, SongEnergy.energetic);
    });

    test("the user's fixes win, the latest one last", () async {
      await fix(ids[0], LabelField.vocals, LabelFixAction.set,
          VocalsValue.instrumental);
      await fix(ids[0], LabelField.mood, LabelFixAction.set, 'sad');
      await fix(ids[0], LabelField.bpm, LabelFixAction.set, '140');
      await fix(ids[1], LabelField.vocals, LabelFixAction.set,
          VocalsValue.voice);
      await fix(ids[1], LabelField.mood, LabelFixAction.clear);
      await fix(ids[1], LabelField.bpm, LabelFixAction.set, '70');
      await fix(ids[1], LabelField.bpm, LabelFixAction.clear);

      final facts = (await repo.libraryFacts()).factsBySongId;
      final first = facts[ids[0]]!;
      expect(first.hasVocals, isFalse);
      expect(first.languageCode, isNull);
      expect(first.mood, SongMood.sad);
      expect(first.bpm, 140);
      expect(first.tempo, SongTempo.fast);
      expect(first.energyWord, SongEnergy.calm); // Fixes keep the AI energy.
      expect(first.fixedFields,
          {LabelField.vocals, LabelField.mood, LabelField.bpm});
      final second = facts[ids[1]]!;
      expect(second.hasVocals, isTrue);
      expect(second.mood, isNull);
      expect(second.bpm, isNull);
    });

    test('facts for some songs only read those songs', () async {
      await fix(ids[1], LabelField.mood, LabelFixAction.set, 'sad');
      final facts = await repo.factsForSongs([ids[1], ids[2], 999]);
      expect(facts.keys, [ids[1]]);
      expect(facts[ids[1]]!.mood, SongMood.sad);
      expect(await repo.factsForSongs(const []), isEmpty);
    });

    test('LabelsRepository.allFixes returns every fix oldest first', () async {
      await fix(ids[1], LabelField.mood, LabelFixAction.set, 'sad');
      await fix(ids[0], LabelField.bpm, LabelFixAction.clear);
      final container = dataTestContainer(db);
      addTearDown(container.dispose);
      final fixes = await container.read(labelsRepositoryProvider).allFixes();
      expect([for (final f in fixes) f.songId], [ids[1], ids[0]]);
    });

    test('default pins: only labels the library has, seeded once', () async {
      final container = dataTestContainer(db);
      addTearDown(container.dispose);
      final labels = container.read(labelsRepositoryProvider);
      final store = InMemorySettingsStore();
      final seeder = DefaultPinsSeeder(KeyValueSettings(store), labels);

      expect(await seeder.seedOnce(), isTrue);
      final pinned = [
        for (final p in await labels.watchPinnedLabels().first) p.label,
      ];
      // K-pop is the only default label with songs (J-pop, Soundtrack,
      // Ambient and Japanese have none here).
      expect(pinned, ['Pop---K-pop']);

      await labels.unpin(LabelKind.style, 'Pop---K-pop');
      expect(await seeder.seedOnce(), isFalse);
      expect(await labels.watchPinnedLabels().first, isEmpty);
    });

    test('default pins resolve short style names to full labels', () {
      final libraryLabels = computeLibraryLabels([
        SongLabelGuesses(
            songId: 1,
            styles: const ['Stage & Screen---Soundtrack'],
            styleScores: const [0.5],
            hasVocals: true,
            languageCode: 'ja',
            languageProbability: 0.9),
      ], const [], const LabelTuning());
      expect(resolveDefaultPins(defaultPins, libraryLabels), [
        (LabelKind.style, 'Stage & Screen---Soundtrack'),
        (LabelKind.language, 'ja'),
      ]);
    });
  });
}
