import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/features/now_playing/chords/chord_band.dart';
import 'package:music_player/features/now_playing/chords/chord_card.dart';
import 'package:music_player/features/now_playing/chords/chord_moment.dart';
import 'package:music_player/features/now_playing/chords/chord_shape_view.dart';
import 'package:music_player/features/now_playing/chords/chords_landscape_layout.dart';
import 'package:music_player/features/now_playing/chords/chords_note.dart';
import 'package:music_player/features/now_playing/chords/chords_pane.dart';
import 'package:music_player/features/now_playing/chords/next_chord_count.dart';
import 'package:music_player/features/now_playing/pane_mode_layout.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> openChords(WidgetTester tester, ChordsKit kit) async {
    await tester.ensureVisible(find.text('Chords'));
    await tester.pump();
    await tester.tap(find.text('Chords'));
    await kit.settle();
  }

  testWidgets('the chords take the width, with slim controls and no bottom buttons', (
    tester,
  ) async {
    usePhoneWindow(tester, size: const Size(915, 412));
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100, opensChords: false);
    await openChords(tester, kit);
    expect(tester.getSize(find.byType(ChordsPane)).width, 915);
    expect(find.text('Queue'), findsNothing);
    expect(find.text('Guitar'), findsOneWidget);
    expect(tester.getRect(find.bySemanticsLabel('Play')).bottom, lessThanOrEqualTo(412));
    await tester.binding.handlePopRoute();
    await kit.settle();
    expect(find.byType(ChordsPane), findsNothing);
    await tester.ensureVisible(find.text('Lyrics'));
    await tester.tap(find.text('Lyrics'));
    await kit.settle();
    expect(find.byType(PaneModeLayout), findsOneWidget);
    expect(find.byType(ChordsLandscapeLayout), findsNothing);
    expect(find.text('Queue'), findsOneWidget);
    await kit.close();
  });

  const styles = <String, Map<String, Object>>{
    'Big chord': {},
    'Cards': {'chords.style': 'cards'},
    'Table': {'chords.style': 'table'},
    'Overview table': {'chords.isOverview': true},
    'Big letters': {'chords.isOverview': true, 'chords.overview': 'bigLetters'},
  };
  for (final (size, statusBar, gestureBar) in const [
    (Size(891, 411), 31.0, 24.0),
    (Size(780, 360), 28.0, 24.0),
  ]) {
    for (final MapEntry(key: style, value: saved) in styles.entries) {
      testWidgets(
        '$style: the buttons and the note are in sight between the bars, ${size.height} high',
        (tester) async {
          usePhoneWindow(tester, size: size);
          final bars = FakeViewPadding(
            top: statusBar * tester.view.devicePixelRatio,
            bottom: gestureBar * tester.view.devicePixelRatio,
          );
          tester.view
            ..padding = bars
            ..viewPadding = bars;
          final kit = ChordsKit(tester);
          await kit.open(chords: usualChords, positionMs: 4100, opensChords: false, saved: saved);
          await openChords(tester, kit);
          final page = find.descendant(
            of: find.byType(ChordsLandscapeLayout),
            matching: find.byType(Scrollable),
          );
          expect(tester.state<ScrollableState>(page.first).position.maxScrollExtent, 0);
          expect(find.byType(ChordsNote).hitTestable(), findsOneWidget);
          expect(
            tester.getRect(find.byType(ChordsNote)).bottom,
            lessThanOrEqualTo(tester.getRect(find.byType(ChordsPane)).bottom),
          );
          await kit.close();
        },
      );
    }
  }

  /// Opens the chords between the status bar and the gesture bar, beside a camera hole.
  Future<ChordsKit> openBetweenBars(
    WidgetTester tester,
    Size size, {
    required double statusBar,
    required Map<String, Object> saved,
  }) async {
    usePhoneWindow(tester, size: size);
    final ratio = tester.view.devicePixelRatio;
    final bars = FakeViewPadding(left: 45 * ratio, top: statusBar * ratio, bottom: 24 * ratio);
    tester.view
      ..padding = bars
      ..viewPadding = bars;
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100, opensChords: false, saved: saved);
    await openChords(tester, kit);
    return kit;
  }

  final instruments = <String, Map<String, Object>>{
    for (final instrument in ChordInstrument.values)
      instrument.name: {'chords.instrument': instrument.name},
    'guitar with a capo': {'chords.instrument': 'guitar', 'chords.guitarCapo': 2},
  };
  final views = <String, Map<String, Object>>{
    for (final style in ['cards', 'table'])
      for (final MapEntry(key: instrument, value: saved) in instruments.entries)
        '$style, $instrument': {...saved, 'chords.style': style},
    'overview, table': {'chords.isOverview': true},
  };
  for (final MapEntry(key: view, value: saved) in views.entries) {
    testWidgets('$view: both chords and the count are in sight on a phone 360 high', (
      tester,
    ) async {
      final kit = await openBetweenBars(tester, const Size(780, 360), statusBar: 28, saved: saved);
      final noteTop = tester.getRect(find.byType(ChordsNote)).top;
      void expectInSight(Finder part) {
        final rect = tester.getRect(part);
        final pane = tester.getRect(find.byType(ChordsPane));
        expect(rect.top, greaterThanOrEqualTo(pane.top), reason: '$part');
        expect(rect.bottom, lessThanOrEqualTo(noteTop), reason: '$part');
        expect(rect.height, greaterThan(0), reason: '$part');
      }

      final isCards = saved['chords.style'] == 'cards';
      final holder = isCards ? find.byType(ChordCard) : find.byType(ChordBand);
      Finder inHolder(Type part, {Finder? of}) =>
          find.descendant(of: of ?? holder, matching: find.byType(part));
      if (isCards) {
        final cards = [for (final element in holder.evaluate()) element.widget as ChordCard]
          ..sort((a, b) => a.moment.index.compareTo(b.moment.index));
        expect(cards.first.isNow, isTrue);
        for (final card in cards.take(2)) {
          expectInSight(inHolder(ItemName, of: find.byWidget(card)));
        }
      } else {
        expect(inHolder(ItemName), findsNWidgets(2));
        expectInSight(inHolder(ItemName).first);
        expectInSight(inHolder(ItemName).last);
      }
      expectInSight(inHolder(NextChordCount));
      if (saved['chords.isOverview'] != true) {
        final shape = inHolder(ChordShapeView).first;
        expectInSight(shape);
        // With a capo there is a line more.
        expect(
          tester.getSize(shape).height,
          greaterThanOrEqualTo(saved['chords.instrument'] == 'piano' ? 48 : 56),
        );
      }
      await kit.close();
    });
  }

  testWidgets('a phone 411 high keeps the usual sizes', (tester) async {
    for (final (style, nameHeight, shapeHeight) in const [
      ('table', 48 * 1.16, 52.3),
      ('cards', 56.0, 89.0),
    ]) {
      final kit = await openBetweenBars(
        tester,
        const Size(891, 411),
        statusBar: 31,
        saved: {'chords.style': style, 'chords.instrument': 'piano'},
      );
      final holder = style == 'cards' ? find.byType(ChordCard) : find.byType(ChordBand);
      Size sizeOf(Type part) =>
          tester.getSize(find.descendant(of: holder, matching: find.byType(part)).first);
      expect(sizeOf(ItemName).height, closeTo(nameHeight, 0.1), reason: style);
      expect(sizeOf(ChordShapeView).height, closeTo(shapeHeight, 0.1), reason: style);
      await kit.close();
    }
  });

  for (final MapEntry(key: style, value: saved) in styles.entries) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('$style fits in landscape, text × $textScale', (tester) async {
        for (final size in const [Size(915, 412), Size(640, 320)]) {
          for (final instrument in [ChordInstrument.guitar, ChordInstrument.piano]) {
            usePhoneWindow(tester, size: size);
            final kit = ChordsKit(tester);
            await kit.open(
              chords: usualChords,
              positionMs: 4100,
              textScale: textScale,
              opensChords: false,
              saved: {...saved, 'chords.instrument': instrument.name, 'chords.guitarCapo': 2},
            );
            await openChords(tester, kit);
            expect(find.byType(ChordsLandscapeLayout), findsOneWidget);
            // Stop and "Get detailed ones" are in this line: in sight without scrolling.
            expect(find.byType(ChordsNote).hitTestable(), findsOneWidget, reason: '$size');
            expect(
              tester.getRect(find.byType(ChordsNote)).bottom,
              lessThanOrEqualTo(tester.getRect(find.byType(ChordsPane)).bottom),
              reason: '$size $instrument',
            );
            for (final positionMs in [14000, 44500]) {
              await kit.player.seekTo(positionMs);
              await kit.settle();
            }
            expect(tester.takeException(), isNull, reason: '$size $instrument');
            await kit.close();
          }
        }
      });
    }
  }
}
