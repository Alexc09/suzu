import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/now_playing/chords/big_chord_view.dart';
import 'package:music_player/features/now_playing/chords/chord_shape_view.dart';
import 'package:music_player/features/now_playing/chords/chord_strip.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final (:name, :brightness, :textScale) in themeVariants) {
    for (final size in const [Size(360, 800), Size(320, 560)]) {
      testWidgets('Big letters fit without shapes, $name, ${size.width} wide', (tester) async {
        usePhoneWindow(tester, size: size);
        final kit = ChordsKit(tester);
        await kit.open(
          chords: usualChords,
          positionMs: 4100,
          brightness: brightness,
          textScale: textScale,
          opensChords: false,
          // The capo of the guitar does not count in Overview.
          saved: {
            'chords.isOverview': true,
            'chords.overview': 'bigLetters',
            'chords.guitarCapo': 2,
          },
        );
        await tester.ensureVisible(find.text('Chords'));
        await tester.pump();
        await tester.tap(find.text('Chords'));
        await kit.settle();
        expect(find.byType(BigChordView), findsOneWidget);
        expect(find.byType(ChordStrip, skipOffstage: false), findsOneWidget);
        expect(find.byType(ChordShapeView, skipOffstage: false), findsNothing);
        expect(find.bySemanticsLabel('B flat major seven'), findsOneWidget);
        for (final positionMs in [14000, 44500]) {
          await kit.player.seekTo(positionMs);
          await kit.settle();
        }
        await expectAccessibleTapTargets(tester);
        expect(tester.takeException(), isNull);
        await kit.close();
      });
    }
  }
}
