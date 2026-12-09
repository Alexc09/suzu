import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/data/chords/chord_quality.dart';
import 'package:music_player/features/now_playing/chords/chord_card.dart';
import 'package:music_player/features/now_playing/chords/chord_shape_view.dart';
import 'package:music_player/features/now_playing/chords/piano_painter.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

/// A made-up song in E major, four beats (2 s) for each chord, so that every change is calm.
SongChords changes() {
  const beat = Duration(milliseconds: 500);
  var start = Duration.zero;
  const chords = <(int, String, int?)>[
    (0, '', null), // C
    (0, 'M7', null), // Cmaj7
    (10, '', 2), // B♭/D
    (6, 'm7-5', 0), // F♯m7♭5/C
    (5, 'm7-5', null), // Fm7♭5
    (4, '7', null), // E7
    (8, 'm', 3), // G♯m/D♯
    (0, '', null), // C
  ];
  return SongChords(
    model: ChordModel.fast,
    keyPitchClass: 4,
    beats: [for (var i = 0; i < 400; i++) beat * i],
    chords: [
      for (final (root, quality, bass) in chords)
        SongChord(
          start: start,
          end: start += beat * 4,
          rootPitchClass: root,
          quality: quality,
          bassPitchClass: bass,
        ),
    ],
  );
}

void main() {
  setUpAll(loadAppFonts);

  /// The keys of the chord playing now, as drawn: their place and how strongly they show.
  ({Rect rect, double opacity}) nowKeys(WidgetTester tester) {
    final finder = find.byWidgetPredicate(
      (widget) =>
          widget is ChordShapeView &&
          widget.instrument == ChordInstrument.piano &&
          widget.size == ChordShapeSize.large,
    );
    expect(finder, findsOneWidget);
    var opacity = 1.0;
    tester.renderObject(finder).visitAncestorsUntilNow((ancestor) {
      if (ancestor is RenderOpacity) opacity *= ancestor.opacity;
    });
    return (rect: tester.getRect(finder), opacity: opacity);
  }

  const layouts = <String, ({Size size, double textScale})>{
    'portrait': (size: phoneSize, textScale: 1),
    'portrait, low phone': (size: Size(360, 640), textScale: 1),
    'large text': (size: phoneSize, textScale: 2),
    'landscape': (size: Size(915, 412), textScale: 1),
  };
  const styles = <String, Map<String, Object>>{
    'Big chord': {'chords.instrument': 'piano'},
    'Table': {'chords.instrument': 'piano', 'chords.style': 'table'},
  };
  for (final MapEntry(key: style, value: saved) in styles.entries) {
    for (final MapEntry(key: layout, value: window) in layouts.entries) {
      testWidgets('$style, piano, $layout: the keys keep their place at every change', (
        tester,
      ) async {
        usePhoneWindow(tester, size: window.size);
        final kit = ChordsKit(tester);
        await kit.open(
          chords: changes(),
          positionMs: 1000,
          textScale: window.textScale,
          disableAnimations: false,
          saved: saved,
        );
        final first = nowKeys(tester).rect;
        for (var change = 1; change < 8; change++) {
          await kit.player.seekTo(change * 2000);
          await tester.pump();
          await tester.pump();
          // In the middle of the 180 ms change, then after it.
          for (final wait in const [60, 300]) {
            await tester.pump(Duration(milliseconds: wait));
            final keys = nowKeys(tester);
            final at = 'change $change, ${wait}ms';
            expect(keys.rect, first, reason: 'moved or resized: $at');
            expect(keys.opacity, 1, reason: 'faded: $at');
          }
        }
        await kit.close();
      });
    }
  }

  /// The keyboards of the piano: the chord now (large) or the next one (small).
  Finder keyboard(ChordShapeSize size) => find.descendant(
    of: find.byWidgetPredicate(
      (widget) =>
          widget is ChordShapeView &&
          widget.instrument == ChordInstrument.piano &&
          widget.size == size,
    ),
    matching: find.byType(CustomPaint),
  );
  PianoPainter painterOf(WidgetTester tester, Finder keys) =>
      tester.widget<CustomPaint>(keys.first).painter! as PianoPainter;
  const fm7b5 = (root: 5, quality: 'm7-5', bass: null) as PlayedChord;
  const e7 = (root: 4, quality: '7', bass: null) as PlayedChord;

  /// Plays on from Fm7♭5 into E7, at 10 s, until the keys start to change.
  Future<void> intoE7(WidgetTester tester, ChordsKit kit, Finder keys) async {
    await kit.player.seekTo(10000);
    for (var i = 0; i < 3 && painterOf(tester, keys).chord != e7; i++) {
      await tester.pump();
    }
    expect(painterOf(tester, keys).chord, e7);
  }

  for (final MapEntry(key: style, value: saved) in styles.entries) {
    testWidgets('$style, piano: the keys change on the same keyboard in 160 ms', (tester) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(chords: changes(), positionMs: 9000, disableAnimations: false, saved: saved);
      final now = keyboard(ChordShapeSize.large);
      final drawn = tester.renderObject(now.first);
      expect(painterOf(tester, now).chord, fm7b5);
      await intoE7(tester, kit, now);
      expect(tester.renderObject(now.first), same(drawn), reason: 'the keyboard was built again');
      await tester.pump(const Duration(milliseconds: 80));
      final half = painterOf(tester, now);
      expect(half.before, fm7b5);
      expect(half.change, inExclusiveRange(0.3, 1));
      if (style == 'Big chord') {
        // The Next box's small keys change the same way.
        expect(painterOf(tester, keyboard(ChordShapeSize.small)).before, isNotNull);
      }
      await tester.pump(const Duration(milliseconds: 70));
      expect(painterOf(tester, now).before, fm7b5, reason: 'still changing at 150 ms');
      await tester.pump(const Duration(milliseconds: 20));
      expect(painterOf(tester, now).before, isNull, reason: 'done by 170 ms');
      expect(painterOf(tester, now).change, 1);
      await kit.close();
    });

    testWidgets('$style, piano, Remove animations: the keys change at once', (tester) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(chords: changes(), positionMs: 9000, saved: saved);
      final now = keyboard(ChordShapeSize.large);
      await intoE7(tester, kit, now);
      expect(painterOf(tester, now).before, isNull);
      expect(painterOf(tester, now).change, 1);
      await kit.close();
    });
  }

  group('Cards, piano', () {
    const cards = {'chords.instrument': 'piano', 'chords.style': 'cards'};
    Rect cardOf(WidgetTester tester, String label) => tester.getRect(
      find.ancestor(
        of: find.bySemanticsLabel(RegExp('^$label, ')),
        matching: find.byType(ChordCard),
      ),
    );

    testWidgets('the card stays and becomes the next chord; its keys change', (tester) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(chords: changes(), positionMs: 9000, disableAnimations: false, saved: cards);
      final now = keyboard(ChordShapeSize.large);
      final place = cardOf(tester, 'F minor seven flat five');
      final drawn = tester.renderObject(now.first);
      await intoE7(tester, kit, now);
      await tester.pump(const Duration(milliseconds: 60));
      expect(cardOf(tester, 'E seven'), place, reason: 'the card glided');
      expect(tester.renderObject(now.first), same(drawn));
      expect(painterOf(tester, now).before, fm7b5);
      await tester.pump(const Duration(milliseconds: 300));
      expect(cardOf(tester, 'E seven'), place);
      await kit.close();
    });

    testWidgets('a sideways drag still glides', (tester) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(chords: changes(), positionMs: 9000, disableAnimations: false, saved: cards);
      final place = cardOf(tester, 'F minor seven flat five');
      final gesture = await tester.startGesture(place.center);
      for (var step = 0; step < 10; step++) {
        await gesture.moveBy(const Offset(-25, 0));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(cardOf(tester, 'F minor seven flat five').left, lessThan(place.left - 200));
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(cardOf(tester, 'E seven').left, greaterThan(place.left + 1), reason: 'jumped');
      await tester.pump(const Duration(milliseconds: 400));
      expect(cardOf(tester, 'E seven').left, place.left);
      await kit.close();
    });
  });
}

extension on RenderObject {
  void visitAncestorsUntilNow(void Function(RenderObject) visit) {
    for (var node = parent; node != null; node = node.parent) {
      visit(node);
    }
  }
}
