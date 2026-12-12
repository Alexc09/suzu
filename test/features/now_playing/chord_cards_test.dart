import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/features/now_playing/chords/chord_card.dart';
import 'package:music_player/features/now_playing/chords/chord_cards_view.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  const cards = {'chords.style': 'cards'};
  final now = find.widgetWithText(PillButton, 'Now');

  /// The left edge and width of a chord's card on the screen.
  Rect place(WidgetTester tester, String label) =>
      tester.getRect(find.bySemanticsLabel(RegExp('^$label, \\d+ beats?, at ')));

  testWidgets('the chord now is the large card at the left, the next one is smaller', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100, saved: cards);
    final width = phoneSize.width;
    expect(place(tester, 'B flat major seven').left, 16);
    expect(place(tester, 'B flat major seven').width, moreOrLessEquals(width * 0.55));
    expect(place(tester, 'G minor seven').left, moreOrLessEquals(16 + width * 0.55 + 10));
    expect(place(tester, 'G minor seven').width, moreOrLessEquals(width * 0.55 * 0.58));
    // B♭maj7 lasts until beat 11.5: its boxes are 8 to 10.
    expect(find.text('Next in 3 beats'), findsOneWidget);
    await kit.close();
  });

  testWidgets('the row glides by one card at the real change; a tap jumps', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 5749, saved: cards, disableAnimations: false);
    expect(place(tester, 'B flat major seven').left, 16);
    await kit.player.seekTo(5750);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(place(tester, 'G minor seven').left, inExclusiveRange(16, 200));
    await tester.pump(const Duration(milliseconds: 260));
    expect(place(tester, 'G minor seven').left, 16);
    await tester.tap(find.bySemanticsLabel(RegExp('^C seven, ')));
    await kit.settle();
    expect(kit.player.state.positionMs, 8010);
    expect(place(tester, 'C seven').left, 16);
    await kit.close();
  });

  testWidgets('short chords and Remove animations swap without motion', (tester) async {
    usePhoneWindow(tester);
    for (final (from, to, label, isReduced) in [
      (10490, 10500, 'A minor', false),
      (5740, 5750, 'G minor seven', true),
    ]) {
      final kit = ChordsKit(tester);
      await kit.open(
        chords: usualChords,
        positionMs: from,
        saved: cards,
        disableAnimations: isReduced,
      );
      await kit.player.seekTo(to);
      await tester.pump();
      await tester.pump();
      expect(place(tester, label).left, 16);
      await kit.close();
    }
  });

  testWidgets('a drag looks ahead card by card; paused it stays, playing it goes back', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100, saved: cards, disableAnimations: false);
    Future<void> lookAhead() async {
      await tester.timedDrag(
        find.byType(ChordCardsView),
        const Offset(-260, 0),
        const Duration(seconds: 1),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 270));
      await tester.pump();
    }

    await lookAhead();
    expect(place(tester, 'G minor seven').left, 16);
    expect(kit.player.state.positionMs, 4100);
    await tester.pump(const Duration(seconds: 5));
    expect(now, findsOneWidget);
    await tester.tap(now);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 430));
    await tester.pump();
    expect(place(tester, 'B flat major seven').left, 16);

    await lookAhead();
    expect(now, findsOneWidget);
    await kit.player.seekTo(2100);
    await kit.player.play();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(now, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 430));
    await tester.pump(const Duration(milliseconds: 16));
    expect(now, findsNothing);
    await kit.close();
  });

  testWidgets('the silence at the end has a card only once it is there', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 44500, saved: cards);
    expect(find.byType(ChordCard), findsOneWidget);
    expect(find.text('Last chord'), findsOneWidget);
    await kit.player.seekTo(60000);
    await kit.settle();
    expect(find.text('No more chords'), findsOneWidget);
    await kit.close();
  });

  for (final (:name, :brightness, :textScale) in themeVariants) {
    for (final instrument in ChordInstrument.values) {
      testWidgets('Cards fit for ${instrument.name}, $name', (tester) async {
        usePhoneWindow(tester, size: const Size(360, 800));
        final kit = ChordsKit(tester);
        await kit.open(
          chords: usualChords,
          positionMs: 4100,
          brightness: brightness,
          textScale: textScale,
          saved: {...cards, 'chords.instrument': instrument.name, 'chords.guitarCapo': 2},
        );
        for (final positionMs in [14000, 44500]) {
          await kit.player.seekTo(positionMs);
          await kit.settle();
        }
        expect(find.byType(ChordCardsView), findsOneWidget);
        await expectAccessibleTapTargets(tester);
        expect(tester.takeException(), isNull);
        await kit.close();
      });
    }
  }
}
