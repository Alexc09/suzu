import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/features/now_playing/chords/chord_band.dart';
import 'package:music_player/features/now_playing/chords/chord_beat_box.dart';
import 'package:music_player/features/now_playing/chords/chord_colors.dart';
import 'package:music_player/features/now_playing/chords/chord_name_text.dart';
import 'package:music_player/features/now_playing/chords/chord_shape_view.dart';
import 'package:music_player/features/now_playing/chords/chord_table.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  const table = {'chords.style': 'table'};
  final now = find.widgetWithText(PillButton, 'Now');
  Finder box(int beat) =>
      find.byWidgetPredicate((widget) => widget is ChordBeatBox && widget.box == beat);
  ChordBeatBox boxOf(WidgetTester tester, int beat) => tester.widget(box(beat));
  double rowTop(WidgetTester tester, int beat) =>
      tester.getTopLeft(box(beat)).dy - tester.getTopLeft(find.byType(ChordTable)).dy;

  testWidgets('a chord on a half beat is in the nearest box; the ring moves on every beat', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 5499, saved: table);
    // G m7 starts at beat 11.5, half-way through box 11, which is its first one.
    expect(boxOf(tester, 11).chordIndex, 3);
    expect(boxOf(tester, 10).isNow, isTrue);
    // Beat 11 starts: the ring goes on, also while B♭maj7 still plays for half a beat.
    await kit.player.seekTo(5500);
    await kit.settle();
    expect(boxOf(tester, 11).isNow, isTrue);
    expect(boxOf(tester, 12).isChordNow, isTrue);
    expect(boxOf(tester, 10).isChordNow, isFalse);
    await kit.player.seekTo(5999);
    await kit.settle();
    expect(boxOf(tester, 11).isNow, isTrue);
    await kit.player.seekTo(6000);
    await kit.settle();
    expect(boxOf(tester, 12).isNow, isTrue);
    await kit.close();
  });

  testWidgets('every chord name looks the same, also where a row starts in the middle of a chord', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, saved: table);
    final names = find.descendant(
      of: find.byType(ChordTable),
      matching: find.byType(ChordNameText),
    );
    final again = [
      for (final beat in tester.widgetList<ChordBeatBox>(
        find.ancestor(of: names, matching: find.byType(ChordBeatBox)),
      ))
        if (beat.box != beat.chords.timeline.items[beat.chordIndex].firstBox) beat,
    ];
    expect(again, isNotEmpty);
    expect({
      for (final name in tester.widgetList<ChordNameText>(names)) (name.size, name.color),
    }, hasLength(1));
    expect(
      {
        for (final text in tester.widgetList<RichText>(
          find.descendant(of: names, matching: find.byType(RichText)),
        ))
          ((text.text as TextSpan).children!.first as TextSpan).style!.fontWeight,
      },
      {AppChordsText.nameWeight},
    );
    await kit.close();
  });

  testWidgets('the large name of the chord playing is on one line beside the neck', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    // G m7.
    await kit.open(chords: usualChords, positionMs: 6000, saved: table);
    final name = find.descendant(of: find.byType(ChordBand), matching: find.byType(ChordNameText));
    expect(tester.widget<ChordNameText>(name.first).name.rest, 'm7');
    expect(find.descendant(of: name.first, matching: find.byType(RichText)), findsOneWidget);
    await kit.close();
  });

  testWidgets('a tap on a first box jumps to the chord, on another one to that beat', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100, saved: table);
    await tester.tap(box(11));
    await kit.settle();
    expect(kit.player.state.positionMs, 5760);
    await tester.tap(box(14));
    await kit.settle();
    expect(kit.player.state.positionMs, 7010);
    await kit.close();
  });

  for (final (name, saved) in [
    ('Table', table),
    ('the Overview table', {'chords.isOverview': true, 'chords.overview': 'table'}),
  ]) {
    testWidgets('$name: every box has the same corners and gaps, in line with the band', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(chords: usualChords, positionMs: 4100, saved: saved);
      Finder tileOf(int beat) =>
          find.descendant(of: box(beat), matching: find.byType(DecoratedBox)).first;
      Rect tile(int beat) => tester.getRect(tileOf(beat));
      for (var beat = 4; beat < 16; beat++) {
        final look = tester.widget<DecoratedBox>(tileOf(beat)).decoration as BoxDecoration;
        expect(look.borderRadius, BorderRadius.circular(14), reason: 'box $beat');
        if (beat % 4 != 3) expect(tile(beat + 1).left - tile(beat).right, closeTo(6, 0.01));
        if (beat < 12) expect(tile(beat + 4).top - tile(beat).bottom, closeTo(6, 0.01));
      }
      final band = tester.getRect(find.byType(ChordBand));
      expect(tile(4).left, closeTo(band.left, 0.01));
      expect(tile(7).right, closeTo(band.right, 0.01));
      await kit.close();
    });
  }

  testWidgets('the row now stays the second one and moves in 300 ms', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 5900, saved: table, disableAnimations: false);
    expect(rowTop(tester, 8), 62);
    await kit.player.seekTo(6000);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(rowTop(tester, 12), inExclusiveRange(62, 124));
    await tester.pump(const Duration(milliseconds: 300));
    expect(rowTop(tester, 12), 62);
    await kit.close();
  });

  testWidgets('with Remove animations the row changes at once', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 5900, saved: table);
    await kit.player.seekTo(6000);
    await tester.pump();
    await tester.pump();
    expect(rowTop(tester, 12), 62);
    await kit.close();
  });

  testWidgets('scrolling looks ahead: paused it stays until Now, playing it goes back', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 6000, saved: table, disableAnimations: false);
    Future<void> lookAhead() async {
      await tester.timedDrag(
        find.byType(ChordTable),
        const Offset(0, -180),
        const Duration(seconds: 1),
      );
      await tester.pump();
    }

    await lookAhead();
    expect(kit.player.state.positionMs, 6000);
    await tester.pump(const Duration(seconds: 5));
    expect(now, findsOneWidget);
    await tester.tap(now);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 430));
    await tester.pump();
    expect(now, findsNothing);
    expect(rowTop(tester, 12), 62);

    await lookAhead();
    await kit.player.play();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2800));
    expect(now, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 430));
    await tester.pump(const Duration(milliseconds: 16));
    expect(now, findsNothing);
    await kit.close();
  });

  for (final (:name, :brightness, :textScale) in themeVariants) {
    for (final (style, saved) in [
      ('Table', table),
      ('the Overview table', {'chords.isOverview': true, 'chords.overview': 'table'}),
    ]) {
      testWidgets('$style, $name: the beat playing now is a ring in primary, with no fill', (
        tester,
      ) async {
        usePhoneWindow(tester, size: const Size(360, 800));
        final kit = ChordsKit(tester);
        await kit.open(
          chords: usualChords,
          positionMs: 4100,
          brightness: brightness,
          textScale: textScale,
          saved: saved,
        );
        BoxDecoration look(int beat) =>
            tester
                    .widget<DecoratedBox>(
                      find.descendant(of: box(beat), matching: find.byType(DecoratedBox)).first,
                    )
                    .decoration
                as BoxDecoration;
        final boxes = tester.widgetList<ChordBeatBox>(find.byType(ChordBeatBox)).toList();
        final nowBox = boxes.singleWhere((each) => each.isNow);
        final colors = ChordColors.of(tester.element(box(nowBox.box)));
        final shade = nowBox.chordIndex.isOdd ? colors.oddBeat : colors.tile;

        final ring = look(nowBox.box);
        expect(ring.color, shade, reason: 'the box keeps its own shade');
        expect(ring.border, Border.all(color: colors.accent, width: 2.5));
        expect((ring.border! as Border).top.strokeAlign, BorderSide.strokeAlignInside);

        // The other boxes of that chord stay as they are.
        final rest = boxes.where((each) => each.isChordNow && !each.isNow).toList();
        expect(rest, isNotEmpty);
        for (final each in rest) {
          expect(look(each.box).color, shade, reason: 'box ${each.box}');
          expect(look(each.box).border, isNull, reason: 'box ${each.box}');
        }

        // The name keeps the text colour.
        final first = boxes.singleWhere(
          (each) =>
              each.isChordNow && each.box == nowBox.chords.timeline.items[each.chordIndex].firstBox,
        );
        final nameText = tester.widget<ChordNameText>(
          find.descendant(of: box(first.box), matching: find.byType(ChordNameText)),
        );
        expect(nameText.color, colors.text);
        expect(tester.takeException(), isNull);
        await kit.close();
      });
    }
  }

  testWidgets('Overview has the same table without shapes', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100, saved: {'chords.isOverview': true});
    expect(find.byType(ChordTable), findsOneWidget);
    expect(find.byType(ChordShapeView), findsNothing);
    expect(tester.getSize(find.byType(ChordBand)).height, 76);
    await kit.close();
  });

  for (final (:name, :brightness, :textScale) in themeVariants) {
    for (final instrument in [...ChordInstrument.values, null]) {
      testWidgets('the table fits for ${instrument?.name ?? 'Overview'}, $name', (tester) async {
        usePhoneWindow(tester, size: const Size(360, 800));
        final kit = ChordsKit(tester);
        await kit.open(
          chords: usualChords,
          positionMs: 4100,
          brightness: brightness,
          textScale: textScale,
          saved: {
            ...table,
            'chords.isOverview': instrument == null,
            'chords.instrument': (instrument ?? ChordInstrument.guitar).name,
            'chords.guitarCapo': 2,
          },
        );
        for (final positionMs in [14000, 44500, 199900]) {
          await kit.player.seekTo(positionMs);
          await kit.settle();
        }
        expect(find.byType(ChordTable), findsOneWidget);
        await expectAccessibleTapTargets(tester);
        expect(tester.takeException(), isNull);
        await kit.close();
      });
    }
  }
}
