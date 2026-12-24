import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/fake_player_service.dart';

import '../../core/iphone_reader_books.dart';
import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

/// Now playing while the song plays and its position moves: every update must name only parts that
/// the iPhone still has (see [IPhoneTree]).
void main() {
  final binding = IPhoneReaderBinding();
  setUpAll(loadAppFonts);

  Future<void> playFor(WidgetTester tester, Duration time) async {
    const frame = Duration(milliseconds: 50);
    for (var passed = Duration.zero; passed < time; passed += frame) {
      await tester.pump(frame);
    }
  }

  /// Opens Now playing with [chords], lets [use] do something, and checks the books.
  Future<void> check(
    WidgetTester tester, {
    bool hasChords = true,
    bool opensChords = true,
    required Future<void> Function(ChordsKit kit) use,
  }) async {
    final semantics = tester.ensureSemantics();
    binding.tree.clear();
    usePhoneWindow(tester);
    final kit = ChordsKit(tester, player: FakePlayerService());
    await kit.open(
      chords: hasChords ? turnaround() : null,
      lrc: madeUpLrc,
      disableAnimations: false,
      opensChords: opensChords,
    );
    await use(kit);
    expect(binding.tree.updates, greaterThan(10), reason: 'the test must see the updates');
    expect(binding.tree.lostParts, isEmpty);
    await kit.close();
    semantics.dispose();
  }

  for (final style in ['bigChord', 'cards', 'table']) {
    testWidgets('chords as $style go by', (tester) async {
      await check(
        tester,
        use: (kit) async {
          await kit.show('piano', style);
          await kit.settle();
          await kit.player.play();
          await playFor(tester, const Duration(seconds: 12));
          await kit.player.pause();
          await kit.settle();
        },
      );
    });
  }

  testWidgets('cover, chords, lyrics and back', (tester) async {
    await check(
      tester,
      opensChords: false,
      use: (kit) async {
        await kit.player.play();
        await playFor(tester, const Duration(seconds: 3));
        for (final button in ['Chords', 'Lyrics', 'Chords', 'Chords']) {
          await tester.tap(find.text(button));
          await kit.settle();
          await playFor(tester, const Duration(seconds: 3));
        }
      },
    );
  });

  testWidgets('the song is analysed while it plays, and has no chords', (tester) async {
    await check(
      tester,
      hasChords: false,
      use: (kit) async {
        await kit.player.play();
        kit.service.sendProgress(kit.ids[0], 0.42);
        await playFor(tester, const Duration(seconds: 2));
        kit.service.finish(kit.ids[0], madeUpChords(const []));
        await kit.settle();
        await playFor(tester, const Duration(seconds: 3));
        expect(find.text('No chords detected'), findsOneWidget);
      },
    );
  });
}
