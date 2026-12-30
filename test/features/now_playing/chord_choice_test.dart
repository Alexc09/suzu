import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chords_repository.dart';
import 'package:music_player/features/now_playing/chords/chord_strip.dart';
import 'package:music_player/features/now_playing/chords/chords_now_button.dart';
import 'package:music_player/features/now_playing/chords/chords_view_model.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

/// The same moments as [usualChords], with a bass note in each chord.
final SongChords _detailed = SongChords(
  model: ChordModel.detailed,
  keyPitchClass: usualChords.keyPitchClass,
  beats: usualChords.beats,
  chords: [
    for (final chord in usualChords.chords)
      SongChord(
        start: chord.start,
        end: chord.end,
        rootPitchClass: chord.rootPitchClass,
        quality: chord.quality,
        bassPitchClass: switch (chord.rootPitchClass) {
          final root? => (root + 4) % 12,
          null => null,
        },
      ),
  ],
);

const _detailedSetting = {'chords.model': 'detailed'};
const _useFast = 'Use Fast for this song';

void main() {
  setUpAll(loadAppFonts);
  testWidgets('Get detailed ones: progress, swap at the same moment, message', (tester) async {
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 2500);
    expect(find.text('Detected by AI, can be wrong.'), findsOneWidget);
    expect(find.text('Fast'), findsOneWidget);

    // The tap area reaches above the line.
    await tester.tapAt(tester.getCenter(find.text('Get detailed ones')) - const Offset(0, 24));
    await kit.settle();
    kit.service.sendProgress(kit.ids[0], 0.42, model: ChordModel.detailed);
    await kit.settle();
    expect(find.text('Detailed chords… 42%'), findsOneWidget);
    expect(find.text('Fast'), findsOneWidget);

    // Looking ahead while paused stays through the swap.
    await tester.drag(find.byType(ChordStrip), const Offset(-200, 0));
    await kit.settle();
    expect(find.byType(ChordsNowButton), findsOneWidget);
    kit.service.finish(kit.ids[0], _detailed);
    await kit.settle();
    expect(find.text('Detailed chords are ready'), findsOneWidget);
    expect(find.text('Detailed'), findsOneWidget);
    expect(find.text('Detected by AI. Some chords can be wrong.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^F major over A')), findsWidgets);
    expect(find.byType(ChordsNowButton), findsOneWidget);
    expect(tester.takeException(), isNull);
    await kit.close();
  });

  testWidgets(
    'while Fast is the setting, a song shows its detailed chords once it has them, unless Fast '
    'is its own pick',
    (tester) async {
      final kit = ChordsKit(tester);
      await kit.open(chords: usualChords);
      expect(kit.settings.model, ChordModel.fast);
      expect(find.text('Fast'), findsOneWidget);
      // Worked out for all songs, or brought from the computer: nobody picked them for this song.
      await tester.runAsync(
        () => ChordsRepository(
          kit.db,
          DateTime.now,
        ).save(kit.ids[0], _detailed, songDurationMs: 200000),
      );
      await kit.settle();
      expect(find.text('Detailed'), findsOneWidget);
      expect(find.text('Detailed chords are ready'), findsNothing);
      unawaited(kit.container.read(songChordActionsProvider).pick(kit.ids[0], ChordModel.fast));
      await kit.settle();
      expect(find.text('Fast'), findsOneWidget);
      expect(kit.service.started, isEmpty);
      await kit.close();
    },
  );

  testWidgets('Detailed alone: the wait, then the chords without a message', (tester) async {
    final kit = ChordsKit(tester);
    await kit.open(saved: _detailedSetting);
    expect(kit.service.started.single.model, ChordModel.detailed);
    expect(find.text('Analysing the song with Detailed chords…'), findsOneWidget);
    expect(find.textContaining('Detailed chords take about as long as the song.'), findsOneWidget);
    expect(find.text(_useFast), findsOneWidget);
    kit.service.finish(kit.ids[0], _detailed);
    await kit.settle();
    expect(find.text('Detailed'), findsOneWidget);
    expect(find.text('Detailed chords are ready'), findsNothing);
    await kit.close();
  });

  for (final (size, line) in const [
    (Size(360, 800), 'Detailed chords… 42% · Working out the time left'),
    (Size(800, 360), 'Detailed chords… 42%'),
  ]) {
    testWidgets('Stop is under the chords, on one line with the progress, $size', (tester) async {
      usePhoneWindow(tester, size: size);
      final kit = ChordsKit(tester);
      await kit.open(chords: usualChords, positionMs: 2500);
      await tester.tap(find.text('Get detailed ones'));
      await kit.settle();
      kit.service.sendProgress(kit.ids[0], 0.42, model: ChordModel.detailed);
      await kit.settle();
      expect(
        tester.getCenter(find.text('Stop')).dy,
        closeTo(tester.getCenter(find.text(line)).dy, 1),
        reason: 'one line, so nothing jumps',
      );
      await tester.tap(find.text('Stop'));
      await kit.settle();
      expect(kit.service.cancelled, [kit.ids[0]]);
      expect(find.text('Stop'), findsNothing);
      expect(find.text('Get detailed ones'), findsOneWidget);
      expect(find.text('Fast'), findsOneWidget);
      await kit.close();
    });
  }

  testWidgets('Stop on a song that waits for its first chords', (tester) async {
    final kit = ChordsKit(tester);
    await kit.open(saved: _detailedSetting);
    expect(find.text('0% · Working out the time left'), findsOneWidget);
    await tester.tap(find.text('Stop'));
    await kit.settle();
    expect(kit.service.cancelled, [kit.ids[0]]);
    expect(find.text('This song isn’t analysed yet'), findsOneWidget);
    expect(find.text('Analyse song'), findsOneWidget);
    expect(find.text(_useFast), findsOneWidget);
    await kit.close();
  });

  testWidgets('a failed Detailed analysis offers Try again and Fast', (tester) async {
    final kit = ChordsKit(tester);
    await kit.open(saved: _detailedSetting);
    kit.service.fail(kit.ids[0], model: ChordModel.detailed);
    await kit.settle();
    expect(find.text('Couldn’t analyse this song'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await kit.settle();
    expect(kit.service.started.last.model, ChordModel.detailed);
    await tester.tap(find.text(_useFast));
    await kit.settle();
    expect(kit.service.started.last.model, ChordModel.fast);
    expect(find.text(_useFast), findsNothing);
    await kit.close();
  });

  testWidgets('Fast picked: Detailed goes on with its percent, then "Show" picks it', (
    tester,
  ) async {
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 2500);
    final actions = kit.container.read(songChordActionsProvider);
    await tester.tap(find.text('Get detailed ones'));
    await kit.settle();
    unawaited(actions.pick(kit.ids[0], ChordModel.fast));
    await kit.settle();
    kit.service.sendProgress(kit.ids[0], 0.42, model: ChordModel.detailed);
    await kit.settle();
    expect(kit.service.cancelled, isEmpty);
    expect(find.text('Detailed chords… 42%'), findsOneWidget);
    expect(find.text('Fast'), findsOneWidget);

    kit.service.finish(kit.ids[0], _detailed);
    await kit.settle();
    expect(find.text('Detailed chords are ready'), findsOneWidget);
    expect(find.text('Fast'), findsOneWidget, reason: 'the fast chords stay');
    expect(find.text('Detected by AI. Some chords can be wrong.'), findsOneWidget);
    await tester.tap(find.text('Show'));
    await kit.settle();
    expect(find.text('Detailed'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^F major over A')), findsWidgets);
    expect(kit.service.started, hasLength(1), reason: 'Show starts nothing');
    await kit.close();
  });

  testWidgets('no chords yet, Fast fails while Detailed runs: the Detailed wait stays', (
    tester,
  ) async {
    final kit = ChordsKit(tester);
    await kit.open(saved: _detailedSetting);
    kit.service.sendProgress(kit.ids[0], 0.3, model: ChordModel.detailed);
    await kit.settle();
    await tester.tap(find.text(_useFast));
    await kit.settle();
    expect(find.text('Analysing the song with Fast chords…'), findsOneWidget);
    kit.service.fail(kit.ids[0]);
    await kit.settle();
    expect(find.text('Analysing the song with Detailed chords…'), findsOneWidget);
    expect(find.text(_useFast), findsNothing);
    expect(find.text('Couldn’t analyse this song'), findsNothing);

    kit.service.fail(kit.ids[0], model: ChordModel.detailed);
    await kit.settle();
    expect(find.text('Couldn’t analyse this song'), findsOneWidget);
    expect(find.text(_useFast), findsNothing);
    await tester.tap(find.text('Try again'));
    await kit.settle();
    expect(kit.service.started.last.model, ChordModel.detailed);
    await kit.close();
  });

  testWidgets('a second song waits; only Detailed failed keeps the fast chords', (tester) async {
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords);
    final actions = kit.container.read(songChordActionsProvider);
    unawaited(actions.pick(kit.ids[1], ChordModel.detailed));
    await kit.settle();
    await tester.tap(find.text('Get detailed ones'));
    await kit.settle();
    expect(find.text('Detailed chords are waiting for another song…'), findsOneWidget);
    kit.service.fail(kit.ids[0], model: ChordModel.detailed);
    await kit.settle();
    expect(find.text('The detailed chords didn’t work.'), findsOneWidget);
    expect(find.text('Fast'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await kit.settle();
    expect(kit.service.started, hasLength(3));
    await kit.close();
  });

  testWidgets('the sheet: picks for this song, rows keep their height, way to Settings', (
    tester,
  ) async {
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords);
    await tester.tap(find.text('Fast'));
    await kit.settle();
    expect(find.text('Chords of this song'), findsOneWidget);
    final everySong = tester.getTopLeft(find.text('For every song'));
    await tester.tap(find.text('Detailed'));
    await kit.settle();
    kit.service.sendProgress(kit.ids[0], 0.42, model: ChordModel.detailed);
    await kit.settle();
    expect(find.text('Working on this song… 42% · Working out the time left'), findsOneWidget);
    expect(tester.getTopLeft(find.text('For every song')), everySong);
    expect(kit.settings.model, ChordModel.fast, reason: 'the setting stays');
    await tester.tap(find.text('For every song'));
    await kit.settle();
    expect(find.text('Chords of this song'), findsNothing);
    expect(tester.takeException(), isNull);
    await kit.close();
  });

  for (final (name, brightness, textScale) in [
    ('light', Brightness.light, 1.0),
    ('dark', Brightness.dark, 1.0),
    ('light 200% text', Brightness.light, 2.0),
  ]) {
    for (final size in const [Size(360, 800), Size(800, 360)]) {
      testWidgets('everything fits, $name, ${size.width} × ${size.height}', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final kit = ChordsKit(tester);
        await kit.open(
          saved: _detailedSetting,
          brightness: brightness,
          textScale: textScale,
          positionMs: 2500,
          opensChords: false,
        );
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Chords'));
        await tester.tap(find.text('Chords'));
        await kit.settle();
        expect(find.text(_useFast), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.runAsync(
          () => ChordsRepository(
            kit.db,
            DateTime.now,
          ).save(kit.ids[0], usualChords, songDurationMs: 200000),
        );
        kit.service.sendProgress(kit.ids[0], 0.42, model: ChordModel.detailed);
        await kit.settle();
        // With large text the line is below the part in sight.
        final isInSight = textScale == 1 || size.width > size.height;
        expect(
          find.textContaining('Detailed chords… 42%'),
          isInSight ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
        kit.service.finish(kit.ids[0], _detailed);
        await kit.settle();
        for (final instrument in ['piano', 'guitar', 'ukulele', 'bass']) {
          for (final style in ['bigChord', 'cards', 'table']) {
            unawaited(kit.show(instrument, style));
            await kit.settle(rounds: 2);
            expect(tester.takeException(), isNull, reason: '$instrument $style');
          }
        }
        await kit.close();
      });
    }
  }
}
