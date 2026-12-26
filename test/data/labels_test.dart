import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';

import 'test_kit.dart';

SongLabelGuesses guesses(
  int songId,
  List<(String, double)> styles, {
  bool hasVocals = true,
  String? language,
  double? confidence,
}) => SongLabelGuesses(
  songId: songId,
  styles: [for (final s in styles) s.$1],
  styleScores: [for (final s in styles) s.$2],
  hasVocals: hasVocals,
  languageCode: language,
  languageProbability: confidence,
);

UserLabelFix fix(int? songId, LabelField field, LabelFixAction action, [String? value]) =>
    UserLabelFix(songId: songId, field: field, action: action, value: value);

void main() {
  const tuning = LabelTuning();

  group('counting rules', () {
    test('a style counts only in the top 3 with a score of at least 0.1', () {
      final labels = computeLibraryLabels(
        [
          guesses(1, [('Pop---K-pop', 0.5), ('Pop---J-pop', 0.1), ('Rock---Indie', 0.09)]),
          guesses(2, [
            ('Rock---Indie', 0.3),
            ('Pop---K-pop', 0.2),
            ('Jazz---Swing', 0.2),
            ('Pop---J-pop', 0.9),
          ]),
        ],
        const [],
        tuning,
      );

      expect(labels.styleCounts, const [
        LabelCount(LabelKind.style, 'Pop---K-pop', 2),
        LabelCount(LabelKind.style, 'Jazz---Swing', 1),
        LabelCount(LabelKind.style, 'Pop---J-pop', 1),
        LabelCount(LabelKind.style, 'Rock---Indie', 1),
      ]);
    });

    test('a language shows only for sung songs with confidence >= 0.7', () {
      final labels = computeLibraryLabels(
        [
          guesses(1, const [], language: 'ko', confidence: 0.7),
          guesses(2, const [], language: 'ko', confidence: 0.69),
          guesses(3, const [], hasVocals: false, language: 'ja', confidence: 0.99),
        ],
        const [],
        tuning,
      );
      expect(labels.languageBySongId, {1: 'ko'});
      expect(labels.languageCounts, const [LabelCount(LabelKind.language, 'ko', 1)]);
    });
  });

  group('user fixes', () {
    final songs = [
      guesses(1, [('Pop---K-pop', 0.5)], language: 'ko', confidence: 0.9),
      guesses(2, [('Pop---K-pop', 0.5)], language: 'ko', confidence: 0.9),
    ];

    test('"Not K-pop" removes the style from that song only', () {
      final labels = computeLibraryLabels(songs, [
        fix(1, LabelField.style, LabelFixAction.remove, 'Pop---K-pop'),
      ], tuning);
      expect(labels.songIdsWithStyle('Pop---K-pop'), [2]);
    });

    test('picking a style adds it; a later fix wins over an earlier one', () {
      final labels = computeLibraryLabels(songs, [
        fix(1, LabelField.style, LabelFixAction.set, 'Pop---Indie Pop'),
        fix(2, LabelField.style, LabelFixAction.remove, 'Pop---K-pop'),
        fix(2, LabelField.style, LabelFixAction.set, 'Pop---K-pop'),
      ], tuning);
      expect(labels.songIdsWithStyle('Pop---Indie Pop'), [1]);
      expect(labels.songIdsWithStyle('Pop---K-pop'), [1, 2]);
    });

    test('"Instrumental" also clears the language', () {
      final labels = computeLibraryLabels(songs, [
        fix(1, LabelField.vocals, LabelFixAction.set, VocalsValue.instrumental),
      ], tuning);
      expect(labels.languageBySongId, {2: 'ko'});
    });

    test('picking a language replaces it even below the confidence rule', () {
      final labels = computeLibraryLabels(
        [guesses(1, const [], language: 'km', confidence: 0.2)],
        [fix(1, LabelField.language, LabelFixAction.set, 'ja')],
        tuning,
      );
      expect(labels.languageBySongId, {1: 'ja'});
    });

    test('"Hide this label" leaves it out of the counts', () {
      final labels = computeLibraryLabels(songs, [
        fix(null, LabelField.style, LabelFixAction.hide, 'Pop---K-pop'),
        fix(null, LabelField.language, LabelFixAction.hide, 'ko'),
      ], tuning);
      expect(labels.styleCounts, isEmpty);
      expect(labels.languageCounts, isEmpty);
    });
  });

  test('short names drop the style group', () {
    expect(shortStyleName('Stage & Screen---Soundtrack'), 'Soundtrack');
    expect(shortStyleName('Pop---K-pop'), 'K-pop');
    expect(shortStyleName('Plain'), 'Plain');
    expect(labelDisplayName(LabelKind.language, 'ja'), 'Japanese');
    expect(labelDisplayName(LabelKind.language, 'xx'), 'xx');
  });

  test('a style is shown in sentence case', () {
    for (final (label, shown) in [
      ('Classical---Neo-Classical', 'Neo-classical'),
      ('Pop---Indie Pop', 'Indie pop'),
      ('Latin---Cha-Cha', 'Cha-cha'),
      ('Rock---Yé-Yé', 'Yé-yé'),
      ('Electronic---Musique Concrète', 'Musique concrète'),
      ('Hip Hop---RnB/Swing', 'R&B/swing'),
      ('Latin---Nueva Cancion', 'Nueva canción'),
      ('Electronic---Drum n Bass', 'Drum and bass'),
      ('Rock---Rock & Roll', 'Rock and roll'),
      ('Hip Hop---Ragga HipHop', 'Ragga hip-hop'),
    ]) {
      expect(shownStyleName(label), shown);
    }
  });

  test('names and abbreviations in a shown style keep their capitals', () {
    for (final (label, shown) in [
      ('Pop---J-pop', 'J-pop'),
      ('Pop---K-pop', 'K-pop'),
      ('Hip Hop---G-Funk', 'G-funk'),
      ('Hip Hop---DJ Battle Tool', 'DJ battle tool'),
      ('Hip Hop---Cut-up/DJ', 'Cut-up/DJ'),
      ('Funk / Soul---Contemporary R&B', 'Contemporary R&B'),
      ('Funk / Soul---P.Funk', 'P.Funk'),
      ('Funk / Soul---UK Street Soul', 'UK street soul'),
      ('Electronic---Hi NRG', 'Hi NRG'),
      ('Electronic---IDM', 'IDM'),
      ('Electronic---Goa Trance', 'Goa trance'),
      ('Electronic---Italo-Disco', 'Italo-disco'),
      ('Jazz---Afro-Cuban Jazz', 'Afro-Cuban jazz'),
      ('Latin---Afro-Cuban', 'Afro-Cuban'),
      ('Latin---Bossanova', 'Bossa nova'),
    ]) {
      expect(shownStyleName(label), shown);
    }
  });

  test('a style that the AI spells in two ways is one style', () {
    expect(isSameStyle('Latin---Bossanova', 'Jazz---Bossa Nova'), isTrue);
  });

  group('repository', () {
    late AppDatabase db;
    late LabelsRepository repo;
    late List<int> songIds;

    setUp(() async {
      db = inMemoryDatabase();
      repo = LabelsRepository(db, FixedClock(DateTime(2026)).asClock, tuning);
      songIds = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
      final random = Random(1);
      for (final id in songIds) {
        await seedAnalysis(db, id, embedding: axisEmbedding(0, random));
      }
    });
    tearDown(() => db.close());

    test('fixes from the database apply, and a repeated fix is kept once', () async {
      final notKpop = fix(songIds[0], LabelField.style, LabelFixAction.remove, 'Pop---K-pop');
      await repo.addFix(notKpop);
      final fixId = await repo.addFix(notKpop);
      expect(await repo.fixesForSong(songIds[0]), hasLength(1));
      expect((await repo.libraryLabels()).songIdsWithStyle('Pop---K-pop'), [songIds[1]]);

      await repo.removeFix(fixId);
      expect((await repo.libraryLabels()).songIdsWithStyle('Pop---K-pop'), songIds);
    });

    test(
      'labels and singing loaded in the background are the same as the other loads give',
      () async {
        final random = Random(2);
        final more = await seedSongs(db, [for (var i = 3; i <= 8; i++) scannedSong(i)]);
        for (final (i, id) in more.indexed) {
          await seedAnalysis(
            db,
            id,
            embedding: axisEmbedding(0, random),
            styles: const [('Pop---K-pop', 0.5), ('Rock---Indie', 0.3)],
            hasVocals: i.isEven,
            languageCode: i < 3 ? 'ja' : 'ko',
          );
        }
        Future<void> vocals(int songId, LabelFixAction action, [String? value]) =>
            repo.addFix(fix(songId, LabelField.vocals, action, value));
        await vocals(more[0], LabelFixAction.set, VocalsValue.instrumental);
        await vocals(more[1], LabelFixAction.set, VocalsValue.voice);
        await vocals(more[2], LabelFixAction.clear);
        await vocals(more[3], LabelFixAction.set, VocalsValue.voice);
        await vocals(more[3], LabelFixAction.remove, VocalsValue.voice);
        await repo.addFix(fix(more[4], LabelField.style, LabelFixAction.remove, 'Pop---K-pop'));
        await repo.addFix(fix(null, LabelField.style, LabelFixAction.hide, 'Rock---Indie'));
        await repo.addTagFamilyFix(
          TagFamilyFix(
            songId: more[5],
            family: TagFamily.mood,
            action: LabelFixAction.set,
            value: SongMood.values.first.name,
          ),
        );

        final (:labels, :singingSongIds) = await repo.labelsWithSingingInBackground();
        final expected = await repo.libraryLabels();
        expect(labels.stylesBySongId, expected.stylesBySongId);
        expect(labels.languageBySongId, expected.languageBySongId);
        expect(labels.styleCounts, expected.styleCounts);
        expect(labels.languageCounts, expected.languageCounts);
        expect(labels.allStyleCounts, expected.allStyleCounts);
        expect(labels.families.moodsBySongId, expected.families.moodsBySongId);

        final facts = await SongFactsRepository(
          db,
          tuning,
          const SongTagTuning(),
        ).factsForSongs([...songIds, ...more]);
        expect(singingSongIds, {
          for (final fact in facts.values)
            if (fact.hasVocals) fact.songId,
        });
        expect(singingSongIds, {...songIds, more[1], more[4]});
      },
    );

    test('hide needs no song; other fixes need one', () {
      expect(
        () => repo.addFix(fix(songIds[0], LabelField.style, LabelFixAction.hide, 'X')),
        throwsArgumentError,
      );
      expect(
        () => repo.addFix(fix(null, LabelField.style, LabelFixAction.set, 'X')),
        throwsArgumentError,
      );
    });

    test('pinned labels keep their order through pin, move and unpin', () async {
      await repo.pin(LabelKind.style, 'Pop---K-pop');
      await repo.pin(LabelKind.language, 'ko');
      await repo.pin(LabelKind.style, 'Rock---Indie');
      await repo.pin(LabelKind.style, 'Pop---K-pop'); // already pinned
      await repo.movePinned(2, 0);
      await repo.unpin(LabelKind.language, 'ko');
      final pinned = await repo.watchPinnedLabels().first;
      expect([for (final p in pinned) p.label], ['Rock---Indie', 'Pop---K-pop']);
      expect([for (final p in pinned) p.position], [0, 1]);
    });
  });
}
