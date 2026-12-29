import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_content.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_sheet.dart';
import 'package:music_player/features/now_playing/chords/progression_marks_line.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/song_info_sheet.dart';
import 'package:music_player/features/now_playing/song_progression_card.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';
import 'now_playing_test_kit.dart';

const _playingNow = 'Playing now';

/// The length of every made-up song.
const _songSeconds = 200;

/// [count] places of a loop, one every 16 s from the start, with nothing between them. In F major: F, Dm,
/// Gm, C for 8 s, or with [isOutsideKey] five chords that do not fit it for 10 s.
SongChords _placesOf(int count, {bool isOutsideKey = false}) => madeUpChords([
  for (var i = 0; i < count; i++) ...[
    for (var round = 0; round < 2; round++)
      ...isOutsideKey
          ? [(9, 'M7', 2.0), (2, 'M7', 2.0), (8, 'm7', 2.0), (1, 'm7', 2.0), (11, 'M7', 2.0)]
          : [(5, '', 2.0), (2, 'm', 2.0), (7, 'm', 2.0), (0, '', 2.0)],
    (null, '', isOutsideKey ? 12.0 : 16.0),
  ],
]);

/// Two loops of chords that do not fit the key, one after the other, each in two places.
SongChords _twoLoopsOutsideKey() => madeUpChords([
  for (var i = 0; i < 2; i++)
    for (final loop in const [
      [(9, 'M7', 2.0), (2, 'M7', 2.0), (8, 'm7', 2.0), (1, 'm7', 2.0), (11, 'M7', 2.0)],
      [(3, 'M7', 2.0), (6, 'm7', 2.0), (4, 'M7', 2.0), (11, 'm7', 2.0), (1, 'M7', 2.0)],
    ]) ...[for (var round = 0; round < 2; round++) ...loop, (null, '', 12.0)],
]);

/// Two wrong chords, then Dm, B♭, F, C in F major from 0:04 to 0:52 and from 1:00 to 1:48.
SongChords _axisFromItsSix() => madeUpChords([
  (8, 'm', 4.0),
  (6, '', 4.0),
  for (var i = 0; i < 2; i++) ...[
    for (var round = 0; round < 6; round++) ...[
      (2, 'm', 4.0),
      (10, '', 4.0),
      (5, '', 4.0),
      (0, '', 4.0),
    ],
    (null, '', 16.0),
  ],
]);

/// Where the same cards show.
enum _Place { sheet, songInfo }

Future<void> _open(WidgetTester tester, ChordsKit kit, _Place place) async {
  final context = tester.element(find.byType(NowPlayingPage));
  switch (place) {
    case _Place.sheet:
      showChordProgressionSheet(context, kit.ids.first);
    case _Place.songInfo:
      showSongInfoSheet(context, kit.ids.first);
  }
  await kit.settle();
  await tester.ensureVisible(
    find.byType(place == _Place.sheet ? ChordProgressionSheet : SongProgressionCard),
  );
  await kit.settle(rounds: 2);
}

/// The line of card [card], from the top.
Finder _line([int card = 0]) => find.byType(ProgressionMarksLine).at(card);

/// What the line paints, from below: the line itself, where the song is, the marks.
Finder _layers() => find.descendant(of: _line(), matching: find.byType(CustomPaint));

/// The spot on the line of [card] where the song is at [seconds].
Offset _spotAt(WidgetTester tester, double seconds, {int card = 0, bool isRtl = false}) {
  final line = tester.getRect(_line(card));
  final x = line.width * seconds / _songSeconds;
  return Offset(isRtl ? line.right - x : line.left + x, line.top + 24);
}

Future<void> _tapAt(
  WidgetTester tester,
  ChordsKit kit,
  double seconds, {
  int card = 0,
  bool isRtl = false,
}) async {
  await tester.ensureVisible(_line(card));
  await kit.settle(rounds: 2);
  await tester.tapAt(_spotAt(tester, seconds, card: card, isRtl: isRtl));
  await kit.settle();
}

bool _isPlayingNowShown(WidgetTester tester) => tester.any(find.text(_playingNow).hitTestable());

RecordingNowPlayingHost _hostOf(ChordsKit kit) =>
    kit.container.read(nowPlayingHostProvider) as RecordingNowPlayingHost;

void main() {
  setUpAll(loadAppFonts);

  group('the room of "Playing now"', () {
    /// From the top of the first card to its line, on a narrow phone with large text, where the words do not fit beside
    /// the numbers.
    Future<double> heightAboveLine(
      WidgetTester tester,
      SongChords chords, {
      required bool isPlayingSong,
      int positionMs = 0,
    }) async {
      usePhoneWindow(tester, size: const Size(360, 800));
      final kit = ChordsKit(tester);
      await kit.open(chords: chords, positionMs: positionMs, opensChords: false, textScale: 2);
      if (!isPlayingSong) await kit.player.skipToNext();
      await _open(tester, kit, _Place.sheet);
      expect(find.textContaining('the numbers may be off'), findsOneWidget);
      final card = find.ancestor(of: _line(), matching: find.byType(DecoratedBox)).first;
      final height = tester.getRect(_line()).top - tester.getRect(card).top;
      await kit.close();
      return height;
    }

    testWidgets('is there only where the words can come and go', (tester) async {
      final oneLoop = _placesOf(3, isOutsideKey: true);
      final twoLoops = _twoLoopsOutsideKey();
      final withoutRoom = await heightAboveLine(tester, oneLoop, isPlayingSong: true);
      expect(await heightAboveLine(tester, oneLoop, isPlayingSong: false), withoutRoom);
      expect(await heightAboveLine(tester, twoLoops, isPlayingSong: false), withoutRoom);
      final playing = await heightAboveLine(tester, twoLoops, isPlayingSong: true);
      expect(playing, greaterThan(withoutRoom));
      expect(
        await heightAboveLine(tester, twoLoops, isPlayingSong: true, positionMs: 190000),
        playing,
        reason: 'between the places the marks stay where they are',
      );
    });
  });

  group('a very long mix', () {
    /// Opens a line with [count] short places, one after the other over the whole made-up song.
    Future<ChordsKit> openLine(WidgetTester tester, int count, {int? playingIndex}) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(opensChords: false);
      final step = const Duration(seconds: _songSeconds) ~/ count;
      showModalBottomSheet<void>(
        context: tester.element(find.byType(NowPlayingPage)),
        builder: (_) => ProgressionMarksLine(
          songId: kit.ids.first,
          places: [for (var i = 0; i < count; i++) (start: step * i, end: step * i + step ~/ 2)],
          songLength: const Duration(seconds: _songSeconds),
          playingIndex: playingIndex,
        ),
      ).ignore();
      await kit.settle();
      return kit;
    }

    List<Semantics> buttons(WidgetTester tester) => tester
        .widgetList<Semantics>(find.descendant(of: _line(), matching: find.byType(Semantics)))
        .where((widget) => widget.properties.button ?? false)
        .toList();

    testWidgets('200 marks: a button each for the screen reader', (tester) async {
      final kit = await openLine(tester, 200, playingIndex: 7);
      final all = buttons(tester);
      expect(all, hasLength(200));
      expect(
        [
          for (final (index, button) in all.indexed)
            if (button.properties.selected!) index,
        ],
        [7],
      );
      await kit.close();
    });

    testWidgets('1,600 marks: a button for each spot, which plays its first place', (tester) async {
      final kit = await openLine(tester, 1600, playingIndex: 5);
      final all = buttons(tester);
      expect(all.length, inInclusiveRange(20, 45));
      expect(
        [for (final button in all) button.properties.selected],
        [true, for (var i = 1; i < all.length; i++) false],
        reason: 'the sixth place is in the first spot',
      );
      all.first.properties.onTap!();
      await kit.settle();
      expect(kit.player.state.positionMs, 0);
      await kit.close();
    });

    testWidgets('1,600 marks: a finger still plays the nearest one', (tester) async {
      final kit = await openLine(tester, 1600);
      await tester.tapAt(_spotAt(tester, 100));
      await kit.settle();
      // The marks are 10 dp wide, so the nearest one's middle starts up to 5 dp before the finger.
      final fiveDp = _songSeconds * 1000 * 5 / tester.getSize(_line()).width;
      expect(kit.player.state.positionMs, closeTo(100000 - fiveDp, 200));
      await kit.close();
    });
  });

  for (final place in _Place.values) {
    group(place.name, () {
      testWidgets('a tap on a mark plays from there, also when paused', (tester) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        await kit.open(chords: verseAndChorus(), positionMs: 140000, opensChords: false);
        await _open(tester, kit, place);
        expect(find.text('2 places · tap one to play'), findsNWidgets(2));
        expect(_isPlayingNowShown(tester), isFalse);

        // The second place of the verse is 1:40 to 2:12.
        await _tapAt(tester, kit, 125);
        expect(kit.player.state.positionMs, 100000);
        expect(kit.player.state.isPlaying, isTrue);
        expect(kit.player.state.currentSongId, kit.ids.first);
        expect(find.text('Playing from 1:40'), findsOneWidget);
        expect(find.text('2 places · tap one to play'), findsOneWidget);
        expect(_isPlayingNowShown(tester), isTrue);

        // The first place of the chorus is 0:32 to 1:04, on the other card.
        await _tapAt(tester, kit, 40, card: 1);
        expect(kit.player.state.positionMs, 32000);
        expect(find.text('Playing from 0:32'), findsOneWidget);
        expect(find.text('Playing from 1:40'), findsNothing);
        expect(_hostOf(kit).playSongFromCalls, isEmpty);
        await kit.close();
      });

      testWidgets(
        'a loop that starts on its 6: numbers and chords as in the list, and a mark plays '
        'from the 6',
        (tester) async {
          usePhoneWindow(tester);
          final kit = ChordsKit(tester);
          await kit.open(chords: _axisFromItsSix(), positionMs: 190000, opensChords: false);
          await _open(tester, kit, place);
          expect(
            find.bySemanticsLabel(
              RegExp('1, 5, 6, 4, Axis progression\nF major, C major, D minor, B flat major'),
            ),
            findsOneWidget,
          );
          for (final (tapped, playsFrom) in [(6.0, 4), (70.0, 60)]) {
            await _tapAt(tester, kit, tapped);
            expect(kit.player.state.positionMs, playsFrom * 1000, reason: 'a tap at $tapped s');
            expect(find.text('Playing from ${playsFrom == 60 ? '1:00' : '0:04'}'), findsOneWidget);
          }
          await kit.close();
        },
      );

      testWidgets('a tap near a mark or between two plays the nearest one', (tester) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        // 0:00 to 0:08, 0:16 to 0:24, 0:32 to 0:40.
        await kit.open(chords: _placesOf(3), positionMs: 190000, opensChords: false);
        await _open(tester, kit, place);
        for (final (tapped, playsFrom) in [
          (10.0, 0),
          (14.0, 16),
          (26.0, 16),
          (30.0, 32),
          (45.0, 32),
          (195.0, 32),
        ]) {
          await _tapAt(tester, kit, tapped);
          expect(kit.player.state.positionMs, playsFrom * 1000, reason: 'a tap at $tapped s');
        }
        expect(find.text('Playing from 0:32'), findsOneWidget);
        expect(find.text(_playingNow), findsNothing, reason: 'the only loop');
        await kit.close();
      });

      testWidgets('one place: a tap anywhere plays it, and only the line says that it plays', (
        tester,
      ) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        await kit.open(chords: _placesOf(1), positionMs: 150000, opensChords: false);
        await _open(tester, kit, place);
        expect(find.text('1 place · tap it to play'), findsOneWidget);
        await _tapAt(tester, kit, 180);
        expect(kit.player.state.positionMs, 0);
        expect(find.text('Playing from 0:00'), findsOneWidget);
        expect(find.text(_playingNow), findsNothing);
        await kit.player.skipToNext();
        await kit.settle();
        expect(find.text('1 place · tap it to play this song'), findsOneWidget);
        await kit.close();
      });

      testWidgets('twelve places: each mark plays its own, on a narrow phone', (tester) async {
        usePhoneWindow(tester, size: const Size(360, 800));
        final kit = ChordsKit(tester);
        await kit.open(chords: _placesOf(12), opensChords: false);
        await _open(tester, kit, place);
        for (var index = 11; index >= 0; index--) {
          await _tapAt(tester, kit, index * 16 + 4);
          expect(kit.player.state.positionMs, index * 16000);
        }
        expect(tester.takeException(), isNull);
        await kit.close();
      });

      for (final isInQueue in [true, false]) {
        testWidgets('a song that is not playing, ${isInQueue ? '' : 'not '}in the queue: a tap '
            'starts it there', (tester) async {
          usePhoneWindow(tester);
          final kit = ChordsKit(tester);
          await kit.open(chords: verseAndChorus(), opensChords: false);
          await _open(tester, kit, place);
          if (isInQueue) {
            await kit.player.skipToNext();
          } else {
            await kit.player.setQueue([queueItem(kit.ids[1])], playWhenReady: false);
          }
          await kit.player.seekTo(110000);
          await kit.settle();
          expect(find.text('2 places · tap one to play this song'), findsNWidgets(2));
          expect(
            find.descendant(
              of: find.byType(ChordProgressionContent),
              matching: find.textContaining('Playing from'),
            ),
            findsNothing,
          );
          expect(find.text(_playingNow), findsNothing);

          await _tapAt(tester, kit, 125);
          expect(_hostOf(kit).playSongFromCalls, [(kit.ids.first, positionMs: 100000)]);
          expect(kit.player.state.positionMs, 110000, reason: 'the other song is not moved');
          expect(find.text('Playing ‘Paper Lanterns’ from 1:40').hitTestable(), findsOneWidget);
          await kit.close();
        });
      }

      testWidgets('each mark is a button for the screen reader', (tester) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        await kit.open(chords: _placesOf(3), positionMs: 17000, opensChords: false);
        await _open(tester, kit, place);
        expect(find.bySemanticsLabel('Where it plays in the song, 3 places'), findsOneWidget);
        for (final (label, isSelected) in [
          ('Play from 0:00', false),
          ('Play from 0:16', true),
          ('Play from 0:32', false),
        ]) {
          final flags = tester.getSemantics(find.bySemanticsLabel(label)).flagsCollection;
          expect(flags.isButton, isTrue, reason: label);
          expect(flags.isSelected == Tristate.isTrue, isSelected, reason: label);
        }
        tester.semantics.tap(find.semantics.byLabel('Play from 0:32'));
        await kit.settle();
        expect(kit.player.state.positionMs, 32000);
        await kit.player.skipToNext();
        await kit.settle();
        expect(find.bySemanticsLabel('Play this song from 0:32'), findsOneWidget);
        await kit.close();
      });

      testWidgets('from right to left the line starts at the right', (tester) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        await kit.open(
          chords: verseAndChorus(),
          positionMs: 50000,
          textDirection: TextDirection.rtl,
          opensChords: false,
        );
        await _open(tester, kit, place);
        // From left to right, the same spot is 0:30, in the first place.
        await _tapAt(tester, kit, 170, isRtl: true);
        expect(kit.player.state.positionMs, 100000);
        final line = tester.getRect(_line());
        expect(
          tester.getRect(find.bySemanticsLabel('Play from 0:00').first).right,
          closeTo(line.right, 0.5),
        );
        expect(
          tester.getCenter(find.text('0:00').hitTestable().first).dx,
          greaterThan(tester.getCenter(find.text('3:20').hitTestable().first).dx),
        );
        await kit.player.seekTo(110000);
        await kit.settle();
        final layers = _layers();
        // The verse at 1:40 to 2:12, its middle at 1:56.
        expect(
          tester.renderObject(layers.last),
          paints.._centeredAt(line.width * (1 - 116 / _songSeconds)),
        );
        expect(
          tester.renderObject(layers.at(1)),
          paints.._centeredAt(line.width * (1 - 110 / _songSeconds)),
        );
        await kit.close();
      });

      testWidgets('text at 200% fits on a narrow phone, and the marks still work', (tester) async {
        usePhoneWindow(tester, size: const Size(360, 800));
        for (final (chords, lastPlace) in [
          (_placesOf(1), 0),
          (_placesOf(12), 176),
          (_placesOf(3, isOutsideKey: true), 32),
        ]) {
          final kit = ChordsKit(tester);
          await kit.open(
            chords: chords,
            positionMs: 199000,
            textScale: largeTextScale,
            opensChords: false,
          );
          await _open(tester, kit, place);
          await _tapAt(tester, kit, 199);
          expect(kit.player.state.positionMs, lastPlace * 1000);
          expect(tester.takeException(), isNull);
          final words = find.descendant(of: _line(), matching: find.textContaining('Playing from'));
          final wordsPlace = tester.getRect(words);
          final line = tester.getRect(_line());
          expect(wordsPlace.top, greaterThanOrEqualTo(line.top + 40), reason: 'under the marks');
          expect(wordsPlace.bottom, lessThanOrEqualTo(line.bottom));
          await kit.close();
        }
      });

      testWidgets('a new position builds nothing in the cards', (tester) async {
        usePhoneWindow(tester);
        final kit = ChordsKit(tester);
        await kit.open(chords: verseAndChorus(), positionMs: 1000, opensChords: false);
        await _open(tester, kit, place);
        final cards = tester.element(find.byType(ChordProgressionContent));
        final built = <String>[];
        debugOnRebuildDirtyWidget = (element, _) {
          var isInCards = identical(element, cards);
          element.visitAncestorElements((ancestor) {
            isInCards = isInCards || identical(ancestor, cards);
            return !isInCards;
          });
          if (isInCards) built.add('${element.widget.runtimeType}');
        };
        addTearDown(() => debugOnRebuildDirtyWidget = null);
        final head = _layers().at(1);
        final width = tester.getSize(_line()).width;
        for (var ms = 1000; ms < 31000; ms += 500) {
          await kit.player.seekTo(ms);
          await tester.pump(const Duration(milliseconds: 16));
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(built, isEmpty);
        expect(tester.renderObject(head), paints.._centeredAt(width * 30.5 / _songSeconds));
        // The next place is on the other card: both change, once.
        await kit.player.seekTo(33000);
        await kit.settle(rounds: 2);
        debugOnRebuildDirtyWidget = null;
        expect(built.where((name) => name == '_LoopCard'), hasLength(2));
        await kit.close();
      });
    });
  }
}

/// A mark or the moving head of a line, its middle [x] from the left side.
extension on PaintPattern {
  void _centeredAt(double x) => something((method, arguments) {
    if (method != #drawRRect) return false;
    final center = (arguments.first as RRect).center;
    return (center.dx - x).abs() < 0.5;
  });
}
