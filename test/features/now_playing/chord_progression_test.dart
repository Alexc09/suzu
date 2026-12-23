import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/chords/progression_numbers.dart';
import 'package:music_player/data/chords/progression_times.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_block.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_line.dart';
import 'package:music_player/features/now_playing/chords/chords_note.dart';
import 'package:music_player/features/now_playing/chords/chords_pane.dart';
import 'package:music_player/features/now_playing/chords/paused_chord_speech.dart';
import 'package:music_player/features/now_playing/chords/playing_chord.dart';
import 'package:music_player/features/now_playing/chords/song_progressions.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/progression_test_kit.dart';
import 'chords_test_kit.dart';

/// F, Dm, Gm7, C7 in F major, again and again: 1-6-2-5.
SongChords _turnaround({int key = 5}) => madeUpChords([
  for (var round = 0; round < 12; round++) ...[(5, '', 4), (2, 'm', 4), (7, 'm7', 4), (0, '7', 4)],
], keyPitchClass: key);

/// F major, 4 beats (2 s) a chord. The verse is 1-6-2-5, the chorus 4-5-3-6, each 41% of the chords:
/// verse 0:00, chorus 0:32, two wrong chords 1:04, chorus 1:08, verse 1:40, other chords 2:12,
/// silence 2:40.
SongChords _verseAndChorus() {
  const verse = [(5, '', 4.0), (2, 'm', 4.0), (7, 'm', 4.0), (0, '', 4.0)];
  const chorus = [(10, '', 4.0), (0, '', 4.0), (9, 'm', 4.0), (2, 'm', 4.0)];
  const wrong = [(8, 'm', 4.0), (6, '', 4.0)];
  return madeUpChords([
    for (var i = 0; i < 4; i++) ...verse,
    for (var i = 0; i < 4; i++) ...chorus,
    ...wrong,
    for (var i = 0; i < 4; i++) ...chorus,
    for (var i = 0; i < 4; i++) ...verse,
    for (final (root, quality, beats) in [...wrong, ...wrong, (4, '', 4.0), ...wrong])
      (root, quality, beats * 2),
  ]);
}

const _verseLine = '1-6-2-5 · Turnaround';
const _chorusLine = '4-5-3-6 · Royal road';

class _FirstChordPlays extends PlayingChordStart {
  @override
  Duration? build() => Duration.zero;
}

/// The text between the two times; null when there is none.
String? _shownLine(WidgetTester tester) {
  final text = find
      .descendant(of: find.byType(ChordProgressionLine), matching: find.byType(Text))
      .hitTestable();
  return tester.any(text) ? tester.widget<Text>(text).data : null;
}

const _line = '1-6-2-5 · Turnaround';
const _numbers = '1-6-2-5';
const _none = 'No repeating chords detected in this song.';

/// The numbers and names in the sheet, from the top.
List<String> _inBlock(WidgetTester tester) => [
  for (final text in tester.widgetList<RichText>(
    find.descendant(of: find.byType(ChordProgressionBlock), matching: find.byType(RichText)),
  ))
    if (text.text.toPlainText(includePlaceholders: false) case final line
        when line.startsWith(RegExp('[1-7]-')))
      // The gap before the name is no letter.
      line.replaceFirstMapped(RegExp('[A-Z]'), (first) => ' ${first[0]}'),
];

Future<void> _openSheet(WidgetTester tester, ChordsKit kit) async {
  await tester.tap(find.text('Fast'));
  await kit.settle();
}

void main() {
  setUpAll(loadAppFonts);

  test('every known progression has a name on screen, unless it has no usual one', () {
    final known = KnownProgressions.parse(File(KnownProgressions.assetPath).readAsStringSync());
    for (final progression in known.progressions) {
      expect(
        AppLocalizationsEn().chordProgressionName(progression.name).isNotEmpty,
        progression.hasUsualName,
        reason: progression.name,
      );
    }
  });

  for (final variant in themeVariants) {
    testWidgets('the line and the sheet, ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(
        chords: _turnaround(),
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      final spoken = find.bySemanticsLabel('Chord progression: 1, 6, 2, 5, Turnaround');
      expect(spoken, findsOneWidget);

      await _openSheet(tester, kit);
      expect(find.bySemanticsLabel('F major, D minor, G minor, C major'), findsOneWidget);
      expect(spoken, findsWidgets);
      expect(
        find.bySemanticsLabel(
          'These chords repeat in this song. Each number is a step of the scale, and 1 is F.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await kit.close();
    });
  }

  testWidgets('a common loop without a usual name: only its numbers', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(
      chords: madeUpChords([
        for (var round = 0; round < 12; round++) ...[
          (0, '', 4),
          (5, '', 4),
          (9, 'm', 4),
          (7, '', 4),
        ],
      ], keyPitchClass: 0),
    );
    expect(_shownLine(tester), '1-4-6-5');
    expect(find.bySemanticsLabel('Chord progression: 1, 4, 6, 5'), findsOneWidget);
    await _openSheet(tester, kit);
    expect(_inBlock(tester), ['1-4-6-5']);
    await kit.close();
  });

  testWidgets('no progression: no line, and the sheet says so', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords);
    expect(find.textContaining('·'), findsNothing);
    await _openSheet(tester, kit);
    expect(find.text(_none), findsOneWidget);
    await kit.close();
  });

  testWidgets('chords that repeat outside the key: the sheet says why it names none', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    // Am, D, G all through, with the key taken for D major.
    await kit.open(
      chords: madeUpChords([
        for (var round = 0; round < 12; round++) ...[(9, 'm', 4), (2, '', 4), (7, '', 4)],
      ], keyPitchClass: 2),
    );
    await _openSheet(tester, kit);
    expect(find.text(_none), findsNothing);
    Finder says(String key) => find.bySemanticsLabel(
      'The same chords repeat, but not all of them fit the key Suzu detected ($key).',
    );
    expect(says('D major'), findsOneWidget);
    await kit.container.read(speedPitchProvider.notifier).setPitch(1);
    await kit.settle();
    // The key's name moves with the chords' names.
    expect(says('E flat major'), findsOneWidget);
    await kit.close();
  });

  testWidgets('the sheet names the chords after pitch and capo, the numbers stay', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: _turnaround());
    await kit.container.read(speedPitchProvider.notifier).setPitch(2);
    await kit.container
        .read(chordsSettingsProvider.notifier)
        .change((settings) => settings.withCapo(7));
    await kit.settle();
    await _openSheet(tester, kit);
    // F up 2 is G; with a capo on fret 7 the hand holds C.
    expect(find.bySemanticsLabel('C major, A minor, D minor, G major'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('1 is C.\$')), findsOneWidget);
    expect(_inBlock(tester), ['1-6-2-5 Turnaround']);
    await kit.close();
  });

  testWidgets('in a minor key 1 is its own first note, also after the user corrects the key', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    // E♭, B♭, Cm, A♭.
    await kit.open(
      chords: madeUpChords(
        [
          for (var round = 0; round < 12; round++) ...[
            (3, '', 4),
            (10, '', 4),
            (0, 'm', 4),
            (8, '', 4),
          ],
        ],
        keyPitchClass: 0,
        isMinorKey: true,
      ),
      keyTag: 'C minor',
    );
    expect(_shownLine(tester), '1-6-3-7 · Axis progression');
    expect(
      find.bySemanticsLabel('Chord progression: 1, 6, 3, 7, Axis progression'),
      findsOneWidget,
    );
    await _openSheet(tester, kit);
    expect(_inBlock(tester), ['1-6-3-7 Axis progression']);
    expect(find.bySemanticsLabel('C minor, A flat major, E flat major, B flat major'), findsOne);
    expect(find.bySemanticsLabel(RegExp('1 is C.\$')), findsOneWidget);

    Future<void> correctKey(String key) async {
      await tester.runAsync(
        () => kit.container
            .read(labelsRepositoryProvider)
            .addFix(
              UserLabelFix(
                songId: kit.ids.first,
                field: LabelField.key,
                action: LabelFixAction.set,
                value: key,
              ),
            ),
      );
      await kit.settle();
    }

    await correctKey('Eb major');
    expect(_inBlock(tester), ['1-5-6-4 Axis progression']);
    expect(find.bySemanticsLabel(RegExp('1 is E flat.\$')), findsOneWidget);
    // Other notes than the key found with the chords: still the key that Song info shows.
    await correctKey('G minor');
    expect(find.bySemanticsLabel(RegExp('1 is G.\$')), findsOneWidget);
    expect(
      find.bySemanticsLabel('Chord progression: 6, 3, 4, flat 2, Axis progression'),
      findsWidgets,
    );
    await kit.close();
  });

  testWidgets('the line moves nothing, in every style and size', (tester) async {
    for (final (size, textScale) in [
      (phoneSize, 1.0),
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 2.0),
      (const Size(800, 360), 1.0),
      (const Size(640, 360), 1.0),
    ]) {
      usePhoneWindow(tester, size: size);
      for (final style in ['bigChord', 'cards', 'table']) {
        Future<List<Rect>> places(int key) async {
          final kit = ChordsKit(tester);
          await kit.open(
            chords: _turnaround(key: key),
            textScale: textScale,
            saved: {'chords.style': style},
            opensChords: false,
          );
          await tester.ensureVisible(find.text('Chords'));
          await tester.tap(find.text('Chords'));
          await kit.settle();
          final shown = switch ((key, textScale)) {
            (5, 1) => _line,
            (5, _) => _numbers,
            _ => null,
          };
          expect(_shownLine(tester), shown, reason: '$size, $textScale, $style');
          expect(
            find.bySemanticsLabel('Chord progression: 1, 6, 2, 5, Turnaround'),
            shown == null ? findsNothing : findsOneWidget,
            reason: 'with the name, also where only the numbers fit: $size, $textScale, $style',
          );
          final rects = [
            for (final part in [
              find.byType(ChordsPane),
              find.byType(ChordsNote, skipOffstage: false),
              find.text('0:00'),
              find.text('3:20'),
            ])
              tester.getRect(part),
          ];
          expect(tester.takeException(), isNull);
          await kit.close();
          return rects;
        }

        // Six semitones off, the same chords fit no key.
        expect(await places(5), await places(11), reason: '$size, $textScale, $style');
      }
    }
  });

  testWidgets('without enough room the name goes first, then the whole line', (tester) async {
    const wide = 300.0;
    final timeline = timelineOf(times(12, 'C Am Dm G'));
    final progressionTimes = ProgressionTimes.of(timeline, findIn(timeline), longestBreakBeats: 12);
    Future<String?> shownIn(double width) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            progressionTimesProvider.overrideWith((ref, songId) => progressionTimes),
            songStepNumbersProvider.overrideWith((ref, songId) => SongStepNumbers.of(timeline)),
            playingChordStartProvider.overrideWith2((_) => _FirstChordPlays()),
          ],
          child: themedApp(
            Center(
              child: SizedBox(width: width, child: const ChordProgressionLine(songId: 1)),
            ),
          ),
        ),
      );
      return _shownLine(tester);
    }

    expect(await shownIn(wide), _line);
    double widthOf(String text) => tester
        .getSize(find.ancestor(of: find.text(text), matching: find.byType(Padding)).first)
        .width;
    final lineWidth = widthOf(_line);
    final numbersWidth = widthOf(_numbers);
    expect(await shownIn(lineWidth), _line);
    expect(await shownIn(lineWidth - 1), _numbers);
    expect(await shownIn(numbersWidth), _numbers);
    expect(await shownIn(numbersWidth - 1), isNull);
    expect(find.semantics.byLabel(RegExp('^Chord progression')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the line follows the song, paused and after a seek, and moves nothing', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: _verseAndChorus());
    List<Rect> places() => [
      tester.getRect(find.byType(ChordsPane)),
      tester.getRect(find.byType(ChordsNote, skipOffstage: false)),
      tester.getRect(find.text('3:20')),
    ];
    final before = places();
    for (final (seconds, line) in [
      (0, _verseLine),
      (31, _verseLine),
      (33, _chorusLine),
      (65, _chorusLine), // Two wrong chords.
      (69, _chorusLine),
      (101, _verseLine),
      (140, null), // Other chords for long.
      (40, _chorusLine),
      (170, null), // Silence.
      (5, _verseLine),
    ]) {
      await kit.player.seekTo(seconds * 1000);
      await kit.settle();
      expect(_shownLine(tester), line, reason: '$seconds s');
      expect(places(), before, reason: '$seconds s');
    }
    await _openSheet(tester, kit);
    expect(_inBlock(tester), ['1-6-2-5 Turnaround', '4-5-3-6 Royal road']);
    await kit.close();
  });

  for (final variant in themeVariants) {
    testWidgets('the sheet has the progression heard first on top, ${variant.name}', (
      tester,
    ) async {
      usePhoneWindow(tester, size: const Size(320, 800));
      final kit = ChordsKit(tester);
      // The chorus comes first and is the shorter one; the key is D♭.
      await kit.open(
        chords: madeUpChords([
          for (var i = 0; i < 4; i++) ...[(6, 'M7', 4), (8, '', 4), (5, 'm', 4), (10, 'm', 4)],
          for (var i = 0; i < 6; i++) ...[(1, '', 4), (10, 'm', 4), (3, 'm', 4), (8, '', 4)],
        ], keyPitchClass: 1),
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      final shares = kit.container.read(songProgressionsProvider(kit.ids.first))!;
      expect([for (final progression in shares) progression.name], ['turnaround', 'royalRoad']);
      await _openSheet(tester, kit);
      expect(_inBlock(tester), ['4-5-3-6 Royal road', '1-6-2-5 Turnaround']);
      for (final spoken in [
        'G flat major, A flat major, F minor, B flat minor',
        'These chords repeat in this song. Each number is a step of the scale, and 1 is D flat.',
      ]) {
        expect(find.bySemanticsLabel(spoken), findsOneWidget);
      }
      final block = find.byType(ChordProgressionBlock);
      expect(
        find.descendant(of: block, matching: find.textContaining(RegExp('[♭♯]'))),
        findsNothing,
        reason: 'the fonts have no signs, so they are drawn',
      );
      expect(tester.takeException(), isNull);
      await kit.close();
    });
  }

  for (final speed in [1.0, 2.0]) {
    testWidgets('it changes in the same frame as the chord, at speed $speed', (tester) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(chords: _verseAndChorus());
      await kit.container.read(speedPitchProvider.notifier).setSpeed(speed);
      await kit.player.seekTo(31700);
      await kit.player.play();
      var lineBuilds = 0;
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.widget is ChordProgressionLine) lineBuilds++;
      };
      final song = tester.widget<PausedChordSpeech>(find.byType(PausedChordSpeech)).song;
      final seen = <String?>{};
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(_shownLine(tester));
        expect(_shownLine(tester), song.chordIndex.value < 16 ? _verseLine : _chorusLine);
      }
      debugOnRebuildDirtyWidget = null;
      expect(seen, {_verseLine, _chorusLine});
      expect(lineBuilds, 1, reason: 'not on each frame');
      await kit.close();
    });
  }

  testWidgets('a flat sign in the line does not make it higher', (tester) async {
    usePhoneWindow(tester);
    Future<Rect> chordsPlace(int key) async {
      final kit = ChordsKit(tester);
      await kit.open(
        chords: madeUpChords([
          for (var i = 0; i < 12; i++) ...[(5, '', 4), (3, '', 4), (10, '', 4)],
        ], keyPitchClass: key),
      );
      expect(_shownLine(tester), key == 5 ? startsWith('1-♭7-4') : isNull);
      final place = tester.getRect(find.byType(ChordsPane));
      await kit.close();
      return place;
    }

    expect(await chordsPlace(5), await chordsPlace(11));
  });
}
