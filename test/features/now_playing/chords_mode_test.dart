import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/features/now_playing/chords/big_chord_view.dart';
import 'package:music_player/features/now_playing/chords/chord_strip.dart';
import 'package:music_player/features/now_playing/chords/chords_pane.dart';
import 'package:music_player/features/now_playing/lyrics/lyrics_pane.dart';
import 'package:music_player/features/now_playing/speed_pitch_sheet.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  /// A chord's name in the view (not in the strip, whose labels say more).
  Finder name(String text) => find.bySemanticsLabel(text);
  Finder nextTile(String text) => find.bySemanticsLabel(RegExp('^Next: $text, at '));
  Finder block(String text, String time) => find.bySemanticsLabel('$text, at $time. Jump there');

  testWidgets('an old saved "off" is ignored: the player has Chords', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(saved: {'chords.isOn': false}, opensChords: false);
    expect(find.text('Chords'), findsOneWidget);
    await kit.close();
  });

  testWidgets('Chords is in the bottom row, Speed and pitch in the menu', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(opensChords: false);
    expect(
      [
        for (final word in ['Add', 'Queue', 'EQ & FX', 'Chords', 'Lyrics'])
          tester.getCenter(find.text(word)).dx,
      ],
      orderedEquals(
        [
          for (final word in ['Add', 'Queue', 'EQ & FX', 'Chords', 'Lyrics'])
            tester.getCenter(find.text(word)).dx,
        ]..sort(),
      ),
    );
    expect(find.text('Speed'), findsNothing);
    await tester.tap(find.byTooltip('More options').hitTestable().first);
    await kit.settle();
    await tester.tap(find.text('Speed and pitch'));
    await kit.settle();
    expect(find.byType(SpeedPitchSheet), findsOneWidget);
    await kit.close();
  });

  testWidgets('Back leaves the chords first; Lyrics and Chords change places', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords);
    await tester.tap(find.text('Lyrics'));
    await kit.settle();
    expect(find.byType(LyricsPane), findsOneWidget);
    expect(find.byType(ChordsPane), findsNothing);
    await tester.tap(find.text('Chords'));
    await kit.settle();
    expect(find.byType(ChordsPane), findsOneWidget);
    await tester.binding.handlePopRoute();
    await kit.settle();
    expect(find.byType(ChordsPane), findsNothing);
    expect(find.text('Chords'), findsOneWidget);
    await kit.close();
  });

  testWidgets('a new song is analysed when Chords is pressed, the next song only on request', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open();
    expect(kit.service.started.map((job) => job.songId), [kit.ids[0]]);
    kit.service.sendProgress(kit.ids[0], 0.42);
    await kit.settle();
    expect(find.text('Analysing the song with Fast chords…'), findsOneWidget);
    expect(
      find.textContaining('Fast chords take a few seconds, or some minutes for a very long song.'),
      findsOneWidget,
    );
    expect(
      tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value,
      0.42,
    );
    kit.service.fail(kit.ids[0]);
    await kit.settle();
    expect(find.text('Couldn’t analyse this song'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await kit.settle();
    expect(kit.service.started, hasLength(2));
    kit.service.finish(kit.ids[0], usualChords);
    await kit.settle();
    expect(find.byType(BigChordView), findsOneWidget);

    await kit.player.skipToNext();
    await kit.settle();
    expect(find.text('This song isn’t analysed yet'), findsOneWidget);
    expect(kit.service.started, hasLength(2));
    await tester.tap(find.text('Analyse song'));
    await kit.settle();
    expect(kit.service.started.last.songId, kit.ids[1]);
    kit.service.finish(kit.ids[1], madeUpChords(const []));
    await kit.settle();
    expect(find.text('No chords detected'), findsOneWidget);
    await kit.close();
  });

  testWidgets('now and next change on the half beat; the count changes on the beat', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    // B♭maj7 plays from beat 8 to 11.5: three beats in the table, boxes 8 to 10.
    await kit.open(chords: usualChords, positionMs: 4100);
    expect(name('B flat major seven'), findsOneWidget);
    expect(nextTile('G minor seven'), findsOneWidget);
    expect(find.text('in 3 beats'), findsOneWidget);
    for (final (positionMs, words) in [
      (4999, 'in 2 beats'),
      (5000, 'in 1 beat'),
      (5749, 'in 1 beat'),
    ]) {
      await kit.player.seekTo(positionMs);
      await kit.settle();
      expect(name('B flat major seven'), findsOneWidget);
      expect(find.text(words), findsOneWidget, reason: '$positionMs ms');
    }
    await kit.player.seekTo(5750);
    await kit.settle();
    expect(name('G minor seven'), findsOneWidget);
    expect(nextTile('C seven'), findsOneWidget);
    await kit.close();
  });

  testWidgets('a long part without chords, then the end of the song', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 14000);
    expect(find.text('No chord'), findsWidgets);
    expect(nextTile('F major'), findsOneWidget);
    expect(find.text('in 0:30'), findsOneWidget);
    await kit.player.seekTo(44500);
    await kit.settle();
    expect(find.text('Last chord'), findsOneWidget);
    await kit.player.seekTo(60000);
    await kit.settle();
    expect(find.text('No more chords'), findsOneWidget);
    await kit.close();
  });

  testWidgets('a tap on Next or on the strip jumps into that chord', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100);
    await tester.tap(nextTile('G minor seven'));
    await kit.settle();
    expect(kit.player.state.positionMs, 5760);
    expect(name('G minor seven'), findsOneWidget);
    await tester.tap(block('C seven', '0:08'));
    await kit.settle();
    expect(kit.player.state.positionMs, 8010);
    await kit.close();
  });

  testWidgets('paused, looking ahead stays until Now; playing, it goes back after 3 s', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100, disableAnimations: false);
    Future<void> lookAhead() async {
      await tester.drag(find.byType(ChordStrip), const Offset(-150, 0));
      await tester.pump(const Duration(milliseconds: 50));
    }

    final now = find.widgetWithText(PillButton, 'Now');
    expect(now, findsNothing);
    await lookAhead();
    expect(now, findsOneWidget);
    expect(kit.player.state.positionMs, 4100);
    await tester.pump(const Duration(seconds: 5));
    expect(now, findsOneWidget);
    await tester.tap(now);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(now, findsNothing);

    await kit.player.play();
    await tester.pump();
    await lookAhead();
    await tester.pump(const Duration(milliseconds: 2800));
    expect(now, findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 16));
    expect(now, findsNothing);
    await kit.close();
  });

  testWidgets('the screen stays on only while the chords show and the song plays', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, isPlaying: true, opensChords: false);
    expect(kit.screen.keepsOn, isFalse);
    await tester.tap(find.text('Chords'));
    await kit.settle();
    expect(kit.screen.keepsOn, isTrue);
    await kit.player.pause();
    await kit.settle();
    expect(kit.screen.keepsOn, isFalse);
    await kit.player.play();
    await kit.settle();
    expect(kit.screen.keepsOn, isTrue);
    await tester.tap(find.text('Chords'));
    await kit.settle();
    expect(kit.screen.keepsOn, isFalse);
    await kit.close();
  });

  testWidgets('the screen reader says the chord only while the song is paused', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 4100);
    Finder said(String text) =>
        find.byWidgetPredicate((w) => w is Semantics && w.properties.label == text);
    expect(said('B flat major seven. Next: G minor seven'), findsOneWidget);
    await kit.player.seekTo(5750);
    await kit.settle();
    final widget = tester.widget<Semantics>(said('G minor seven. Next: C seven'));
    expect(widget.properties.liveRegion, isTrue);
    await kit.player.play();
    await kit.settle();
    expect(
      find.byWidgetPredicate((w) => w is Semantics && (w.properties.liveRegion ?? false)),
      findsNothing,
    );
    await kit.close();
  });

  for (final isReduced in [false, true]) {
    testWidgets('a new chord comes in from the right, Remove animations: $isReduced', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final kit = ChordsKit(tester);
      await kit.open(chords: usualChords, positionMs: 5740, disableAnimations: isReduced);
      await kit.player.seekTo(5750);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      final early = tester.getTopLeft(name('G minor seven')).dx;
      await tester.pump(const Duration(milliseconds: 200));
      final late = tester.getTopLeft(name('G minor seven')).dx;
      expect(early, isReduced ? late : greaterThan(late));
      await kit.close();
    });
  }

  testWidgets('pitch moves the names, a capo shows the shape to hold', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 2100);
    expect(name('F major'), findsOneWidget);
    for (final (pitch, chord) in [(0.3, 'F major'), (0.6, 'F sharp major')]) {
      await kit.container.read(speedPitchProvider.notifier).setPitch(pitch);
      await kit.settle();
      expect(name(chord), findsOneWidget, reason: 'the nearest whole semitone at $pitch');
    }
    await kit.container.read(speedPitchProvider.notifier).setPitch(2);
    await kit.settle();
    expect(name('G major'), findsOneWidget);
    await kit.container.read(chordsSettingsProvider.notifier).change((s) => s.withCapo(3));
    await kit.settle();
    expect(name('E major'), findsOneWidget);
    expect(name('sounds like G major'), findsOneWidget);
    expect(find.text('Guitar · capo 3'), findsOneWidget);
    await kit.close();
  });

  testWidgets('the sheet changes the view at once and stays open', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 2100);
    await tester.tap(find.text('Guitar'));
    await kit.settle();
    await tester.tap(find.byTooltip('Capo up one fret'));
    await kit.settle();
    expect(find.text('Fret 1'), findsOneWidget);
    expect(kit.settings.guitarCapo, 1);
    await tester.tap(find.text('Left-handed'));
    await kit.settle();
    expect(kit.settings.isLeftHanded, isTrue);
    await tester.tap(find.text('Piano'));
    await kit.settle();
    expect(kit.settings.instrument, ChordInstrument.piano);
    expect(find.text('Capo'), findsNothing);
    expect(find.text('Left-handed'), findsNothing);
    await tester.tap(find.text('Cards'));
    await kit.settle();
    expect(kit.settings.style, ChordStyle.cards);
    await tester.tap(find.text('Overview'));
    await kit.settle();
    await tester.tap(find.text('Big letters'));
    await kit.settle();
    expect(kit.settings.overview, ChordOverview.bigLetters);
    await tester.tap(find.text('Shapes'));
    await kit.settle();
    expect(kit.settings.isOverview, isFalse);
    expect(kit.settings.instrument, ChordInstrument.piano);
    expect(find.text('Chords view'), findsOneWidget);
    await kit.close();
  });

  for (final (:name, :brightness, :textScale) in themeVariants) {
    for (final instrument in ChordInstrument.values) {
      testWidgets('${instrument.name} fits with its sheet, $name', (tester) async {
        usePhoneWindow(tester, size: const Size(360, 800));
        final kit = ChordsKit(tester);
        await kit.open(
          chords: usualChords,
          positionMs: 4100,
          brightness: brightness,
          textScale: textScale,
          saved: {
            'chords.instrument': instrument.name,
            'chords.guitarCapo': 2,
            'chords.ukuleleCapo': 2,
          },
        );
        expect(find.byType(BigChordView), findsOneWidget);
        await kit.player.seekTo(14000);
        await kit.settle();
        await kit.player.seekTo(44500);
        await kit.settle();
        await tester.tap(find.bySemanticsLabel(RegExp('^Chords view: ')));
        await kit.settle();
        expect(find.text('Chords view'), findsOneWidget);
        await expectAccessibleTapTargets(tester);
        expect(tester.takeException(), isNull);
        await kit.close();
      });
    }
  }

  for (final size in const [Size(320, 560), Size(800, 360)]) {
    testWidgets('nothing overflows at ${size.width} × ${size.height}', (tester) async {
      usePhoneWindow(tester, size: size);
      final kit = ChordsKit(tester);
      await kit.open(chords: usualChords, positionMs: 4100, opensChords: false);
      await tester.ensureVisible(find.text('Chords'));
      await tester.pump();
      await tester.tap(find.text('Chords'));
      await kit.settle();
      expect(find.byType(BigChordView), findsOneWidget);
      expect(tester.takeException(), isNull);
      await kit.close();
    });
  }
}
