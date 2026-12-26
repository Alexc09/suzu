import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/key_name.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/tag_fixes/tag_fix.dart';
import 'package:music_player/features/tag_fixes/tag_fix_actions.dart';
import 'package:music_player/features/tag_fixes/tag_fix_wording.dart';
import 'package:music_player/features/tag_fixes/wrong_tag_data.dart';
import 'package:music_player/features/tag_fixes/wrong_tag_options.dart';

import '../../data/test_kit.dart';

UserLabelFix fix(LabelField field, LabelFixAction action, [String? value]) =>
    UserLabelFix(songId: 1, field: field, action: action, value: value);

WrongTagData tagData({
  List<StyleGuess> guesses = const [
    StyleGuess('Pop---K-pop', 0.62),
    StyleGuess('Electronic---Synth-pop', 0.09),
  ],
  Map<String, int> styleCounts = const {
    'Classical---Ballad': 40,
    'Pop---K-pop': 12,
  },
  List<String> knownStyles = const [
    'Pop---K-pop',
    'Rock---Punk',
    'Folk---Polka',
  ],
  String? languageCode = 'km',
  Map<String, int> languageCounts = const {'ja': 30, 'en': 20},
  String? shownLanguage,
}) => WrongTagData(
  songId: 1,
  title: 'Made-up Song',
  artist: 'Made-up Band',
  styleGuesses: guesses,
  aiHasVocals: true,
  aiLanguageCode: languageCode,
  aiLanguageProbability: 0.41,
  aiBpm: 123,
  aiMusicalKey: 'C# major',
  fixes: const [],
  shownLanguageCode: shownLanguage,
  songCountByStyle: styleCounts,
  songCountByLanguage: languageCounts,
  knownStyles: knownStyles,
  labelTuning: const Tuning().labels,
  tagTuning: const Tuning().songTags,
);

void main() {
  final l10n = AppLocalizationsEn();

  group('currentChoice', () {
    test(
      'a picked style is saved as clear then set, and reads back as the pick',
      () {
        final fixes = [
          fix(LabelField.style, LabelFixAction.clear),
          fix(LabelField.style, LabelFixAction.set, 'Pop---J-pop'),
        ];
        expect(
          currentChoice(LabelField.style, fixes),
          const StyleChoice('Pop---J-pop'),
        );
      },
    );

    test('"Not K-pop" from a label page is not a sheet choice', () {
      final fixes = [
        fix(LabelField.style, LabelFixAction.remove, 'Pop---K-pop'),
      ];
      expect(currentChoice(LabelField.style, fixes), isNull);
    });

    test('voice: set and "don\'t tag" read back; other fields are ignored', () {
      expect(
        currentChoice(LabelField.vocals, [
          fix(LabelField.vocals, LabelFixAction.set, 'instrumental'),
        ]),
        const VoiceChoice(hasSinging: false),
      );
      expect(
        currentChoice(LabelField.vocals, [
          fix(LabelField.vocals, LabelFixAction.clear),
        ]),
        const VoiceChoice(hasSinging: null),
      );
      expect(
        currentChoice(LabelField.bpm, [
          fix(LabelField.key, LabelFixAction.set, 'C major'),
        ]),
        isNull,
      );
    });
  });

  group('choice lists', () {
    test(
      'with nothing typed: the AI guesses first, then the biggest styles, no repeats',
      () {
        final options = styleOptions(tagData(), '', l10n);
        expect(
          [for (final o in options.shown) o.label],
          ['Pop---K-pop', 'Electronic---Synth-pop', 'Classical---Ballad'],
        );
        expect(options.shown.first.aiScore, 0.62);
        expect(options.shown.first.songCount, 12);
        expect(options.hasMore, isFalse);
      },
    );

    test('typing searches every style the AI knows, word starts first', () {
      final options = styleOptions(tagData(), 'p', l10n);
      // "Punk", "Polka" and "K-pop" all have a word starting with p; most songs first.
      expect([for (final o in options.shown) o.label].first, 'Pop---K-pop');
      expect(options.shown, hasLength(3));
      expect(styleOptions(tagData(), 'zz', l10n).shown, isEmpty);
    });

    test('a genre finds its styles by the shown name and by the old one', () {
      final data = tagData(knownStyles: ['Stage & Screen---Score', 'Rock---Punk']);
      for (final typed in ['film, games', 'Stage & Screen']) {
        final found = styleOptions(data, typed, l10n).shown;
        expect([for (final o in found) o.label], ['Stage & Screen---Score'], reason: typed);
      }
    });

    test('more than 30 matches are cut, and say so', () {
      final many = [
        for (var i = 0; i < maxChoicesShown + 5; i++) 'Rock---Rock $i',
      ];
      final options = styleOptions(tagData(knownStyles: many), 'rock', l10n);
      expect(options.shown, hasLength(maxChoicesShown));
      expect(options.hasMore, isTrue);
    });

    test(
      'languages with nothing typed: the AI guess, then the most common',
      () {
        final options = languageOptions(tagData(), '', l10n);
        expect([for (final o in options.shown) o.code], ['km', 'ja', 'en']);
        expect(options.shown.first.isAiGuess, isTrue);
        expect(
          [
            for (final o in languageOptions(tagData(), 'japa', l10n).shown)
              o.code,
          ],
          ['ja'],
        );
      },
    );

    test(
      'tempo suggestions stay inside 40–250 BPM; keys parse only known notes',
      () {
        expect(tempoSuggestions(123), (half: 62, double: 246));
        expect(tempoSuggestions(70), (half: null, double: 140));
        expect(tempoSuggestions(130), (half: 65, double: null));
        expect(parseKey('C# minor'), (note: 'C#', scale: KeyScale.minor));
        expect(parseKey('H major'), isNull);
      },
    );
  });

  group('wording', () {
    test('snackbars name what changed, and say when the language went too', () {
      expect(
        fixDoneText(l10n, const StyleChoice('Pop---J-pop'), hadLanguage: false),
        'Style set to J-pop',
      );
      expect(
        fixDoneText(
          l10n,
          const VoiceChoice(hasSinging: false),
          hadLanguage: true,
        ),
        'Marked Instrumental. Language removed too.',
      );
      expect(
        fixDoneText(
          l10n,
          const VoiceChoice(hasSinging: false),
          hadLanguage: false,
        ),
        'Marked Instrumental',
      );
      expect(
        fixDoneText(l10n, const TempoChoice(null), hadLanguage: false),
        'Tempo tag removed',
      );
      expect(
        fixDoneText(l10n, const KeyChoice('C# major'), hadLanguage: false),
        'Key set to C# major',
      );
    });

    test('the AI guess lines follow the honesty rules', () {
      final data = tagData();
      expect(aiGuessText(l10n, data, LabelField.bpm), 'Tempo 123 BPM (medium)');
      expect(aiGuessText(l10n, data, LabelField.key), 'Key: C# major');
      expect(aiGuessText(l10n, data, LabelField.style), 'K-pop');
    });
  });

  group('TagFixActions with the in-memory database', () {
    late AppDatabase db;
    late TagFixActions actions;

    setUp(() => db = inMemoryDatabase());
    tearDown(() => db.close());

    Future<int> seedSong({required bool hasVocals}) async {
      final container = dataTestContainer(db);
      addTearDown(container.dispose);
      actions = container.read(tagFixActionsProvider);
      final id = (await seedSongs(db, [
        scannedSong(1, title: 'Made-up Song'),
      ])).single;
      await seedAnalysis(
        db,
        id,
        embedding: axisEmbedding(0, Random(1)),
        hasVocals: hasVocals,
      );
      return id;
    }

    Future<LibraryLabels> labels() =>
        dataTestContainer(db).read(labelsRepositoryProvider).libraryLabels();

    test('"don\'t tag" on the voice also hides the language', () async {
      final songId = await seedSong(hasVocals: true);
      final undo = await actions.apply(
        songId,
        const VoiceChoice(hasSinging: null),
      );
      expect((await labels()).languageBySongId[songId], isNull);
      await undo();
      expect((await labels()).languageBySongId[songId], 'ko');
    });

    test(
      'Back to the AI\'s guess on a language also undoes its linked "Has singing"',
      () async {
        final songId = await seedSong(hasVocals: false);
        await actions.apply(songId, const LanguageChoice('ja'));
        expect((await labels()).languageBySongId[songId], 'ja');

        final undo = await actions.backToAiGuess(songId, LabelField.language);
        expect(await db.labelQueries.fixesForSong(songId), isEmpty);
        expect((await labels()).languageBySongId[songId], isNull);

        await undo!();
        final restored = await db.labelQueries.fixesForSong(songId);
        expect(
          {for (final f in restored) f.field},
          {LabelField.language, LabelField.vocals},
        );
        expect((await labels()).languageBySongId[songId], 'ja');
      },
    );
  });
}
