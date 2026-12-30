import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/chords/own_progressions_repository.dart';
import 'package:music_player/data/chords/progression_numbers.dart';
import 'package:music_player/data/chords/progression_times.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_content.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_line.dart';
import 'package:music_player/features/now_playing/chords/chords_note.dart';
import 'package:music_player/features/now_playing/chords/chords_pane.dart';
import 'package:music_player/features/now_playing/chords/paused_chord_speech.dart';
import 'package:music_player/features/now_playing/chords/playing_chord.dart';
import 'package:music_player/features/now_playing/chords/song_detection.dart';
import 'package:music_player/features/now_playing/chords/song_progressions.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/library_progressions_kit.dart';
import '../../data/chords/progression_test_kit.dart';
import 'chords_test_kit.dart';

const _verseLine = '1-6-2-5 · Turnaround';
const _chorusLine = '4-5-3-6 · Royal road';

class _FirstChordPlays extends PlayingChordStart {
  @override
  Duration? build() => Duration.zero;
}

/// A ♭ or ♯ in the line is a drawing.
const _sign = '\uFFFC';

/// The text between the two times; null when there is none.
String? _shownLine(WidgetTester tester) {
  final text = find
      .descendant(of: find.byType(ChordProgressionLine), matching: find.byType(Text))
      .hitTestable();
  if (!tester.any(text)) return null;
  final shown = tester.widget<Text>(text);
  return shown.data ?? shown.textSpan!.toPlainText();
}

const _line = '1-6-2-5 · Turnaround';
const _numbers = '1-6-2-5';

/// The numbers and names in the sheet, from the top. Each card holds the room of "Playing now" between
/// the two, also while the words are hidden.
List<String> _inSheet(WidgetTester tester) {
  final texts = [
    for (final text in tester.widgetList<RichText>(
      find.descendant(of: find.byType(ChordProgressionContent), matching: find.byType(RichText)),
    ))
      text.text.toPlainText(includePlaceholders: false),
  ]..removeWhere((text) => text == 'Playing now');
  return [
    for (final (index, text) in texts.indexed)
      if (text.startsWith(RegExp('[1-7]-'))) '$text ${texts[index + 1]}',
  ];
}

Future<void> _openSheet(WidgetTester tester, ChordsKit kit) async {
  await tester.tap(find.byType(ChordProgressionLine));
  await kit.settle();
}

const _onlyThisSongs = 'This song’s own loop. It isn’t in the list of chord progressions.';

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
        chords: turnaround(),
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      final spoken = find.bySemanticsLabel('Chord progression: 1, 6, 2, 5, Turnaround');
      expect(spoken, findsOneWidget);

      await _openSheet(tester, kit);
      expect(
        find.bySemanticsLabel(
          'Chord progression: 1, 6, 2, 5, Turnaround\nF major, D minor, G minor, C major',
        ),
        findsOneWidget,
        reason: 'read as one',
      );
      expect(
        find.bySemanticsLabel('Each number is a step of the F major scale, so 1 is F.'),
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
    expect(_inSheet(tester), ['1-4-6-5 No name']);
    await kit.close();
  });

  testWidgets(
    'a loop of the song\'s own says so, but not one that differs from a blues in its lengths',
    (tester) async {
      usePhoneWindow(tester);
      for (final (loop, name) in [
        ([(5, ''), (0, ''), (7, ''), (9, 'm'), (4, 'm')], _onlyThisSongs),
        ([(0, ''), (5, ''), (0, ''), (7, ''), (5, '')], 'No name'),
      ]) {
        final kit = ChordsKit(tester);
        await kit.open(
          chords: madeUpChords([
            for (var round = 0; round < 12; round++)
              for (final (root, quality) in loop) (root, quality, 4),
          ], keyPitchClass: 0),
        );
        await _openSheet(tester, kit);
        expect(_inSheet(tester).single, endsWith(' $name'));
        await kit.close();
      }
    },
  );

  testWidgets('the sheet names the chords after pitch and capo, the numbers stay', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: turnaround());
    await kit.container.read(speedPitchProvider.notifier).setPitch(2);
    await kit.container
        .read(chordsSettingsProvider.notifier)
        .change((settings) => settings.withCapo(7));
    await kit.settle();
    await _openSheet(tester, kit);
    // F up 2 is G; with a capo on fret 7 the hand holds C.
    expect(find.bySemanticsLabel(RegExp('C major, A minor, D minor, G major\$')), findsOneWidget);
    expect(
      find.bySemanticsLabel('Each number is a step of the C major scale, so 1 is C.'),
      findsOneWidget,
    );
    expect(_inSheet(tester), ['1-6-2-5 Turnaround']);
    await kit.close();
  });

  /// Gm, C, F, Dm with the key taken for C major: a turnaround in F that starts on its 2.
  SongChords aFifthOff({int up = 0}) => madeUpChords([
    for (var round = 0; round < 12; round++)
      for (final (root, quality) in [(7, 'm'), (0, ''), (5, ''), (2, 'm')])
        ((root + up) % 12, quality, 4),
  ], keyPitchClass: up);

  testWidgets('numbers that count from another key than the one shown name it in brackets', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: aFifthOff());
    expect(_shownLine(tester), '1-6-2-5 · Turnaround (in F major)');
    expect(
      find.bySemanticsLabel('Chord progression: 1, 6, 2, 5, Turnaround (in F major)'),
      findsOneWidget,
    );
    await _openSheet(tester, kit);
    expect(_inSheet(tester).single, startsWith('1-6-2-5 Turnaround (in '));
    // The name stands out, the key behind it is quiet.
    final name = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((text) => text.text)
        .singleWhere((text) => text.toPlainText().startsWith('Turnaround (in '));
    final colors = Theme.of(tester.element(find.byType(ChordProgressionContent))).colorScheme;
    TextStyle styleAt(int offset) {
      TextStyle? style;
      name.visitChildren((span) {
        if (span is TextSpan && (span.text ?? '').isNotEmpty) {
          if (span.text!.startsWith(offset == 0 ? 'Turnaround' : ' (in ')) {
            style = (name as TextSpan).style!.merge(span.style);
          }
        }
        return true;
      });
      return style!;
    }

    expect((styleAt(0).fontWeight, styleAt(0).color), (FontWeight.w600, colors.onSurface));
    expect((styleAt(1).fontWeight, styleAt(1).color), (FontWeight.w400, colors.onSurfaceVariant));
    expect(
      find.bySemanticsLabel(
        'Chord progression: 1, 6, 2, 5, Turnaround (in F major)\n'
        'F major, D minor, G minor, C major',
      ),
      findsOneWidget,
    );
    for (final sentence in [
      'Each number is a step of the F major scale, so 1 is F.',
      'The chords fit this key better than the song’s own key, C major.',
    ]) {
      expect(find.bySemanticsLabel(sentence), findsOneWidget);
    }
    await kit.close();
  });

  testWidgets('the key in brackets follows Pitch and the capo, and is read out in words', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    // F up 7 is C; with a capo on fret 2 the hand holds B flat.
    await kit.open(chords: aFifthOff());
    await kit.container.read(speedPitchProvider.notifier).setPitch(-5);
    await kit.container
        .read(chordsSettingsProvider.notifier)
        .change((settings) => settings.withCapo(2));
    await kit.settle();
    expect(_shownLine(tester), '1-6-2-5 · Turnaround (in B$_sign major)');
    expect(find.bySemanticsLabel(RegExp(r'Turnaround \(in B flat major\)$')), findsOneWidget);
    await _openSheet(tester, kit);
    expect(
      find.bySemanticsLabel('The chords fit this key better than the song’s own key, F major.'),
      findsOneWidget,
    );
    await kit.close();
  });

  testWidgets('no brackets once the user has set that key', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: aFifthOff(), keyTag: 'F major');
    expect(_shownLine(tester), '1-6-2-5 · Turnaround');
    await _openSheet(tester, kit);
    expect(find.bySemanticsLabel(RegExp('fit this key better')), findsNothing);
    await kit.close();
  });

  for (final textScale in [1.0, 2.0]) {
    testWidgets('the key in brackets on a narrow phone, text x$textScale', (tester) async {
      usePhoneWindow(tester, size: const Size(320, 800));
      final kit = ChordsKit(tester);
      // The longest key: D♭ major, taken for A♭ major.
      await kit.open(chords: aFifthOff(up: 8), textScale: textScale);
      expect(
        _shownLine(tester),
        anyOf(
          '1-6-2-5 · Turnaround (in D$_sign major)',
          '1-6-2-5 (in D$_sign major)',
          '1-6-2-5',
          isNull,
        ),
      );
      await _openSheet(tester, kit);
      expect(find.bySemanticsLabel(RegExp(r'\(in D flat major\)')), findsWidgets);
      expect(tester.takeException(), isNull);
      await kit.close();
    });
  }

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
    expect(_inSheet(tester), ['1-6-3-7 Axis progression']);
    expect(
      find.bySemanticsLabel(RegExp('C minor, A flat major, E flat major, B flat major\$')),
      findsOne,
    );
    Finder says(String key, String note) =>
        find.bySemanticsLabel('Each number is a step of the $key scale, so 1 is $note.');
    expect(says('C minor', 'C'), findsOneWidget);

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
    expect(_inSheet(tester), ['1-5-6-4 Axis progression']);
    expect(says('E flat major', 'E flat'), findsOneWidget);
    // Other notes than the key found with the chords: still the key that Song info shows.
    await correctKey('G minor');
    expect(says('G minor', 'G'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Chord progression: 6, 3, 4, flat 2, Axis progression')),
      findsWidgets,
    );
    // The chords take the signs of that key too.
    await correctKey('C# minor');
    expect(says('C sharp minor', 'C sharp'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('D sharp major')), findsOneWidget);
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
            chords: turnaround(key: key),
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
            progressionLineJobProvider.overrideWith(
              (ref, songId) => (songId: songId, model: ChordModel.fast),
            ),
            progressionTimesProvider.overrideWith((ref, job) => progressionTimes),
            allProgressionsProvider.overrideWithValue(realKnownProgressions),
            songStepNumbersProvider.overrideWith((ref, job) => SongStepNumbers.of(timeline)),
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
        .getSize(find.ancestor(of: find.text(text), matching: find.byType(InkWell)).first)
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

  testWidgets('the line shows all through the song, follows it after a seek, and moves nothing', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: verseAndChorus());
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
      (140, _verseLine), // Other chords for long: the last one stays.
      (40, _chorusLine),
      (170, _verseLine), // Silence.
      (5, _verseLine),
    ]) {
      await kit.player.seekTo(seconds * 1000);
      await kit.settle();
      expect(_shownLine(tester), line, reason: '$seconds s');
      expect(places(), before, reason: '$seconds s');
    }
    await _openSheet(tester, kit);
    expect(_inSheet(tester), ['1-6-2-5 Turnaround', '4-5-3-6 Royal road']);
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
      final shares = kit.container.read(
        songProgressionsProvider((songId: kit.ids.first, model: ChordModel.fast)),
      )!;
      expect([for (final progression in shares) progression.name], ['turnaround', 'royalRoad']);
      await _openSheet(tester, kit);
      expect(_inSheet(tester), ['4-5-3-6 Royal road', '1-6-2-5 Turnaround']);
      for (final spoken in [
        'G flat major, A flat major, F minor, B flat minor',
        'Each number is a step of the D flat major scale, so 1 is D flat.',
      ]) {
        expect(find.bySemanticsLabel(RegExp('$spoken\$')), findsOneWidget);
      }
      final block = find.byType(ChordProgressionContent);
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
      await kit.open(chords: verseAndChorus());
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
      expect(_shownLine(tester), key == 5 ? startsWith('1-${_sign}7-4') : isNull);
      final place = tester.getRect(find.byType(ChordsPane));
      await kit.close();
      return place;
    }

    expect(await chordsPlace(5), await chordsPlace(11));
  });
}
