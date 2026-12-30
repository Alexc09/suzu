import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_content.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_line.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the chords of a loop are in the notation picked', (tester) async {
    usePhoneWindow(tester);
    // F, Dm, G dim, C.
    final chords = madeUpChords([
      for (var round = 0; round < 12; round++) ...[
        (5, '', 4), (2, 'm', 4), (7, 'dim', 4), (0, '', 4), //
      ],
    ]);
    for (final (notation, name) in [('full', 'Gdim'), ('jazz', 'G°')]) {
      final kit = ChordsKit(tester);
      await kit.open(chords: chords, saved: {'chords.notation': notation});
      await tester.tap(find.byType(ChordProgressionLine));
      await kit.settle();
      expect(
        find.descendant(
          of: find.byType(ChordProgressionContent),
          matching: find.text(name, findRichText: true),
        ),
        findsOneWidget,
        reason: notation,
      );
      await kit.close();
    }
  });
}
