import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/features/now_playing/chords/chords_note.dart';
import 'package:music_player/features/now_playing/chords/chords_pane.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

/// F, Dm, Gm7, C7 in F major, again and again: 1-6-2-5.
SongChords _turnaround({int key = 5}) => madeUpChords([
  for (var round = 0; round < 12; round++) ...[(5, '', 4), (2, 'm', 4), (7, 'm7', 4), (0, '7', 4)],
], keyPitchClass: key);

const _line = '1-6-2-5 · Turnaround';
const _none = 'No repeating chords found in this song.';

Future<void> _openSheet(WidgetTester tester, ChordsKit kit) async {
  await tester.tap(find.text('Fast'));
  await kit.settle();
}

void main() {
  setUpAll(loadAppFonts);

  test('every known progression has a name on screen', () {
    final known = KnownProgressions.parse(File(KnownProgressions.assetPath).readAsStringSync());
    for (final progression in known.progressions) {
      expect(
        AppLocalizationsEn().chordProgressionName(progression.name),
        isNotEmpty,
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
      expect(find.text('F – Dm – Gm – C'), findsOneWidget);
      expect(find.bySemanticsLabel('F major, D minor, G minor, C major'), findsOneWidget);
      expect(spoken, findsWidgets);
      expect(
        find.text(
          'These chords repeat in this song. Each number is a step of the scale, and 1 is F.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await kit.close();
    });
  }

  testWidgets('no progression: no line, and the sheet says so', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords);
    expect(find.textContaining('·'), findsNothing);
    await _openSheet(tester, kit);
    expect(find.text(_none), findsOneWidget);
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
    expect(find.text('C – Am – Dm – G'), findsOneWidget);
    expect(find.textContaining('1 is C.'), findsOneWidget);
    expect(find.text(_line), findsWidgets);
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
          expect(
            find.text(_line),
            key == 5 ? findsOneWidget : findsNothing,
            reason: '$size, $textScale, $style',
          );
          if (key == 5) {
            expect(
              find.bySemanticsLabel(RegExp('^Chord progression')),
              textScale > 1 ? findsNothing : findsOneWidget,
              reason: 'left out where it does not fit: $size, $textScale, $style',
            );
          }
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
}
