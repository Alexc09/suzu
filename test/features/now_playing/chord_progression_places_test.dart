import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_content.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_line.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_sheet.dart';
import 'package:music_player/features/now_playing/chords/chords_pane.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/song_info_sheet.dart';
import 'package:music_player/features/now_playing/song_loudness_card.dart';
import 'package:music_player/features/now_playing/song_progression_card.dart';
import 'package:music_player/core/glass/glass_slider.dart';
import 'package:music_player/platform/models.dart';

import 'package:music_player/shared/progressions/yours_badge.dart';
import 'package:music_player/shared/song_lists/progression_pages.dart';

import '../../core/ui_test_kit.dart';
import '../../data/chords/own_progressions_kit.dart';
import 'chords_test_kit.dart';
import 'now_playing_test_kit.dart';

const _none = 'No repeating chords detected in this song.';
const _onlyThisSongs = 'This song’s own loop. It isn’t in the list of chord progressions.';
const _two = 'Two loops repeat in this song.';
const _notAnalysed =
    'The chords of this song aren’t analysed yet. Its chord progression shows once they are.';
const _openChords = 'Open Chords';
const _playingNow = 'Playing now';

/// Am, G, D all through, with the key taken for D major. It has no usual name in G major either.
SongChords _outsideKey() => madeUpChords([
  for (var round = 0; round < 12; round++) ...[(9, 'm', 4), (7, '', 4), (2, '', 4)],
], keyPitchClass: 2);

/// F, B♭, C again and again: it has no usual name when it starts on 5.
SongChords _unnamed() => madeUpChords([
  for (var round = 0; round < 12; round++) ...[(5, '', 4), (7, 'm', 4), (9, 'm', 4), (2, 'm', 4)],
]);

/// Where the same content shows.
enum _Place { sheet, songInfo }

/// The sheet opens from code here: a song without a loop has no line under the seek bar to tap.
Future<void> _open(WidgetTester tester, ChordsKit kit, _Place place, {int song = 0}) async {
  final context = tester.element(find.byType(NowPlayingPage));
  switch (place) {
    case _Place.sheet:
      showChordProgressionSheet(context, kit.ids[song]);
    case _Place.songInfo:
      showSongInfoSheet(context, kit.ids[song]);
  }
  await kit.settle();
  await tester.ensureVisible(
    find.byType(place == _Place.sheet ? ChordProgressionSheet : SongProgressionCard),
  );
  await kit.settle(rounds: 2);
}

Finder _inContent(Finder finder) =>
    find.descendant(of: find.byType(ChordProgressionContent), matching: finder);

/// The numbers of the loop that has "Playing now"; null when none has.
String? _playing(WidgetTester tester) {
  final label = find.bySemanticsLabel(RegExp(_playingNow));
  if (!tester.any(label)) return null;
  return RegExp('progression: ([0-9, ]+[0-9])').firstMatch(tester.getSemantics(label).label)![1];
}

void main() {
  setUpAll(loadAppFonts);

  for (final place in _Place.values) {
    group(place.name, () {
      for (final variant in themeVariants) {
        for (final width in [360.0, 412.0]) {
          testWidgets('every state fits, ${variant.name}, $width wide', (tester) async {
            usePhoneWindow(tester, size: Size(width, 800));
            for (final (chords, words) in [
              (turnaround(), ['Turnaround']),
              (verseAndChorus(), [_two, 'Turnaround', 'Royal road', _playingNow]),
              (_unnamed(), [_onlyThisSongs]),
              (usualChords, [_none]),
              (_outsideKey(), ['Am', 'G', 'D']),
              (null, [_notAnalysed]),
            ]) {
              final kit = ChordsKit(tester);
              await kit.open(
                chords: chords,
                brightness: variant.brightness,
                textScale: variant.textScale,
                opensChords: false,
              );
              await _open(tester, kit, place);
              for (final word in words) {
                expect(_inContent(find.text(word, findRichText: true)), findsWidgets, reason: word);
              }
              expect(tester.takeException(), isNull, reason: words.first);
              await kit.close();
            }
          });
        }
      }

      testWidgets('chords that repeat outside the key show without numbers', (tester) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        await kit.open(chords: _outsideKey(), opensChords: false);
        await _open(tester, kit, place);
        Finder says(String key) => find.bySemanticsLabel(
          'The same chords repeat, but not all of them fit the song’s key, $key. '
          'The key may be wrong, so the numbers may be off.',
        );
        expect(says('D major'), findsOneWidget);
        expect(
          find.bySemanticsLabel('Chord progression: 5, 4, 1\nNo name\nA minor, G major, D major'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('Each number is a step of the D major scale, so 1 is D.'),
          findsOneWidget,
        );
        // The key's name moves with the chords' names.
        await kit.container.read(speedPitchProvider.notifier).setPitch(1);
        await kit.settle();
        expect(says('E flat major'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            'Chord progression: 5, 4, 1\nNo name\nB flat minor, A flat major, E flat major',
          ),
          findsOneWidget,
        );
        await kit.close();
      });

      testWidgets('"Playing now" follows the song', (tester) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        await kit.open(chords: verseAndChorus(), opensChords: place == _Place.sheet);
        await _open(tester, kit, place);
        for (final (seconds, numbers) in [
          (0, '1, 6, 2, 5'),
          (33, '4, 5, 3, 6'),
          (101, '1, 6, 2, 5'),
          (140, null), // Other chords for long.
          (40, '4, 5, 3, 6'),
        ]) {
          await kit.player.seekTo(seconds * 1000);
          await kit.settle();
          expect(_playing(tester), numbers, reason: '$seconds s');
        }
        // The next song plays, and the sheet stays on this one.
        await kit.player.skipToNext();
        await kit.settle();
        expect(find.text('Royal road'), findsOneWidget);
        expect(_playing(tester), isNull);
        await kit.close();
      });

      testWidgets('one loop has no "Playing now"', (tester) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        await kit.open(chords: turnaround(), opensChords: place == _Place.sheet);
        await _open(tester, kit, place);
        expect(find.text('Turnaround'), findsOneWidget);
        expect(find.text(_playingNow), findsNothing);
        expect(find.text(_two), findsNothing);
        await kit.close();
      });

      testWidgets('from right to left the numbers and chords keep their order', (tester) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        await kit.open(
          chords: verseAndChorus(),
          textDirection: TextDirection.rtl,
          opensChords: false,
        );
        await _open(tester, kit, place);
        double leftOf(String chord) =>
            tester.getRect(_inContent(find.text(chord, findRichText: true)).first).left;
        expect(leftOf('F'), lessThan(leftOf('Dm')));
        // The numbers have small gaps between them, which count as signs in the text.
        final numbers = tester.getRect(
          _inContent(
            find.byWidgetPredicate(
              (widget) =>
                  widget is RichText &&
                  widget.text.toPlainText(includePlaceholders: false) == '1-6-2-5',
            ),
          ),
        );
        final card = tester.getRect(find.byType(ChordProgressionContent));
        expect(numbers.right, greaterThan(card.center.dx), reason: 'at the start of the line');
        expect(tester.takeException(), isNull);
        await kit.close();
      });
    });
  }

  group('one that the user made', () {
    final own = ownProgression('Rainy day loop', ['1*', '2*', '3*', '6*']);

    for (final place in _Place.values) {
      for (final variant in themeVariants) {
        testWidgets('has its name and "Yours" (${place.name}, ${variant.name})', (tester) async {
          usePhoneWindow(tester, size: const Size(360, 800));
          final kit = ChordsKit(tester);
          await kit.open(
            chords: _unnamed(),
            own: own,
            brightness: variant.brightness,
            textScale: variant.textScale,
            opensChords: false,
          );
          await _open(tester, kit, place);
          expect(_inContent(find.text('Rainy day loop')), findsOneWidget);
          expect(_inContent(find.byType(YoursBadge)), findsOneWidget);
          expect(find.text(_onlyThisSongs), findsNothing);
          expect(
            find.bySemanticsLabel(
              RegExp(r'Chord progression: 1, 2, 3, 6, Rainy day loop\nYours\n'),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          await kit.close();
        });
      }
    }

    testWidgets('its name shows under the seek bar', (tester) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(chords: _unnamed(), own: own, positionMs: 1000);
      expect(find.text('1-2-3-6 · Rainy day loop'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Chord progression: 1, 2, 3, 6, Rainy day loop'),
        findsOneWidget,
      );
      await kit.close();
    });
  });

  testWidgets('"All chord progressions" ends the sheet, not Song info, and Back returns to it', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(
      chords: turnaround(),
      opensChords: false,
      pages: ProgressionPages(
        openAll: (context) => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('the page')))),
      ),
    );
    await _open(tester, kit, _Place.songInfo);
    expect(find.text('All chord progressions'), findsNothing);
    Navigator.of(tester.element(find.byType(ChordProgressionContent))).pop();
    await kit.settle();
    await _open(tester, kit, _Place.sheet);
    await tester.tap(find.text('All chord progressions'));
    await kit.settle();
    Navigator.of(tester.element(find.text('the page'))).pop();
    await kit.settle();
    expect(find.text('All chord progressions').hitTestable(), findsOneWidget);
    await kit.close();
  });

  testWidgets('the line opens the sheet with the name of the song, and never seeks', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: turnaround(), positionMs: 1000);
    final line = tester.getRect(
      find.descendant(of: find.byType(ChordProgressionLine), matching: find.byType(InkWell)).first,
    );
    final semantics = tester.getSemantics(
      find.bySemanticsLabel('Chord progression: 1, 6, 2, 5, Turnaround'),
    );
    expect(semantics.flagsCollection.isButton, isTrue);
    for (final spot in [
      line.center,
      line.topCenter + const Offset(0, 1), // The seek bar's touch area reaches here.
      line.topCenter - const Offset(0, 6),
      line.bottomCenter + const Offset(0, 6),
    ]) {
      await tester.tapAt(spot);
      await kit.settle();
      expect(
        find.descendant(
          of: find.byType(ChordProgressionSheet),
          matching: find.text(madeUpTitles.first),
        ),
        findsOneWidget,
        reason: '$spot',
      );
      Navigator.of(tester.element(find.byType(ChordProgressionSheet))).pop();
      await kit.settle();
      expect(kit.player.state.positionMs, 1000);
    }
    // Beside the line and above it the seek bar still works, also on the times.
    final bar = tester.getRect(find.byType(GlassSlider).first);
    await tester.tapAt(tester.getRect(find.text('3:20')).topCenter + const Offset(0, 2));
    await kit.settle();
    expect(kit.player.state.positionMs, greaterThan(150000));
    await tester.tapAt(bar.center);
    await kit.settle();
    expect(kit.player.state.positionMs, closeTo(100000, 3000));
    expect(find.byType(ChordProgressionSheet), findsNothing);
    await kit.close();
  });

  testWidgets('"Chords of this song" has only Fast, Detailed and "For every song"', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: turnaround());
    await tester.tap(find.text('Fast'));
    await kit.settle();
    expect(find.text('Chords of this song'), findsOneWidget);
    expect(find.text('For every song'), findsOneWidget);
    expect(find.byType(ChordProgressionContent), findsNothing);
    await kit.close();
  });

  testWidgets('Song info: no progression, and nothing under the seek bar', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords);
    expect(
      find.descendant(of: find.byType(ChordProgressionLine), matching: find.byType(InkWell)),
      findsNothing,
    );
    await _open(tester, kit, _Place.songInfo);
    expect(find.text(_none, findRichText: true), findsOneWidget);
    await kit.close();
  });

  testWidgets('"Open Chords" shows the chords and starts no analysis', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(opensChords: false);
    await _open(tester, kit, _Place.songInfo);
    expect(kit.service.started, isEmpty);
    await tester.tap(find.text(_openChords));
    await kit.settle();
    expect(find.byType(SongInfoSheet), findsNothing);
    expect(find.byType(ChordsPane), findsOneWidget);
    expect(find.text('This song isn’t analysed yet'), findsOneWidget);
    expect(kit.service.started, isEmpty);
    await kit.close();
  });

  testWidgets('"Open Chords" is not there for a song that does not play any more', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(opensChords: false);
    await _open(tester, kit, _Place.songInfo, song: 1);
    expect(find.text(_notAnalysed, findRichText: true), findsOneWidget);
    expect(find.text(_openChords), findsNothing);
    await kit.close();
  });

  testWidgets('Song info works out nothing before it has stopped moving', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: verseAndChorus(), opensChords: false);
    showSongInfoSheet(tester.element(find.byType(NowPlayingPage)), kit.ids.first);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(SongProgressionCard, skipOffstage: false), findsOneWidget);
    expect(find.byType(ChordProgressionContent, skipOffstage: false), findsNothing);
    await kit.settle();
    expect(find.byType(ChordProgressionContent, skipOffstage: false), findsOneWidget);
    await kit.close();
  });

  testWidgets('the card stands above Loudness', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: turnaround(), opensChords: false, keyTag: 'F major');
    kit.sound.levelledSongs[kit.ids.first] = const LevelledSong(
      loudnessLufs: -22.5,
      origin: LoudnessOrigin.measured,
      isLevellingOn: true,
      targetLufs: -14,
      gainDb: 8.5,
      missingDb: 0,
      isFromNextStart: false,
      outputKind: SoundOutputKind.phoneSpeaker,
      outputName: '',
    );
    await _open(tester, kit, _Place.songInfo);
    final card = tester.getRect(find.byType(SongProgressionCard));
    expect(tester.getRect(find.text('Energy', skipOffstage: false)).bottom, lessThan(card.top));
    final loudness = find.byType(SongLoudnessCard, skipOffstage: false);
    expect(tester.getRect(loudness).top, greaterThan(card.bottom));
    await kit.close();
  });
}
