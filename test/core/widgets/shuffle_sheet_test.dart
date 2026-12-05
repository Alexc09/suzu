import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/shuffle/shuffle_sheet.dart';

import '../ui_test_kit.dart';

const _reason = 'Needs AI tags. Import saved tags in Settings.';

void main() {
  setUpAll(loadAppFonts);

  late List<ShuffleChoice> chosen;
  setUp(() => chosen = []);

  Future<void> show(
    WidgetTester tester,
    ShuffleSheetOptions options, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Material(
          child: ShuffleSheet(options: options, onChosen: chosen.add),
        ),
        brightness: brightness,
        textScale: textScale,
      ),
    );
    await tester.pumpAndSettle();
  }

  const fromPlaylist = ShuffleSheetOptions(
    canUseSimilarityInList: true,
    canUseSimilarityInLibrary: true,
  );

  for (final variant in themeVariants) {
    testWidgets('the sheet in ${variant.name}', (tester) async {
      await show(
        tester,
        const ShuffleSheetOptions(
          offersOff: true,
          currentKind: ShuffleKind.random,
          canUseSimilarityInList: false,
          canUseSimilarityInLibrary: true,
        ),
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(find.text('This playlist'), findsOneWidget);
      expect(find.text('Whole library'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      expect(find.text('Shuffle by similarity'), findsOneWidget);
      expect(find.text(_reason), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('a row picks its kind with the selected scope', (tester) async {
    await show(tester, fromPlaylist);
    expect(find.text('Off'), findsNothing, reason: 'a page offers no Off');
    await tester.tap(find.text('Songs play in random order.'));
    await tester.tap(find.text('Whole library'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shuffle by similarity'));
    expect(chosen, const [
      ShuffleChoice(ShuffleKind.random, ShuffleScope.thisList),
      ShuffleChoice(ShuffleKind.similarity, ShuffleScope.wholeLibrary),
    ]);
  });

  testWidgets(
    'Shuffle by similarity is disabled with its reason when no song has AI tags',
    (tester) async {
      await show(
        tester,
        const ShuffleSheetOptions(
          canUseSimilarityInList: false,
          canUseSimilarityInLibrary: false,
        ),
      );
      expect(find.text(_reason), findsOneWidget);
      await tester.tap(find.text('Shuffle by similarity'));
      await tester.tap(find.text('Whole library'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shuffle by similarity'));
      expect(chosen, isEmpty);
    },
  );

  testWidgets(
    'the reason follows the scope: tags only elsewhere in the library',
    (tester) async {
      await show(
        tester,
        const ShuffleSheetOptions(
          canUseSimilarityInList: false,
          canUseSimilarityInLibrary: true,
        ),
      );
      expect(find.text(_reason), findsOneWidget);
      await tester.tap(find.text('Whole library'));
      await tester.pumpAndSettle();
      expect(find.text(_reason), findsNothing);
      await tester.tap(find.text('Shuffle by similarity'));
      expect(chosen, const [
        ShuffleChoice(ShuffleKind.similarity, ShuffleScope.wholeLibrary),
      ]);
    },
  );

  testWidgets('from the whole library there is no scope to choose', (
    tester,
  ) async {
    await show(
      tester,
      const ShuffleSheetOptions(
        hasListScope: false,
        canUseSimilarityInList: false,
        canUseSimilarityInLibrary: true,
      ),
    );
    expect(find.text('This playlist'), findsNothing);
    expect(find.text('Whole library'), findsNothing);
    await tester.tap(find.text('Songs play in random order.'));
    expect(chosen, const [
      ShuffleChoice(ShuffleKind.random, ShuffleScope.wholeLibrary),
    ]);
  });

  testWidgets('the kind that is on has a tick and reads as selected', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await show(
      tester,
      const ShuffleSheetOptions(
        offersOff: true,
        currentKind: ShuffleKind.off,
        canUseSimilarityInList: true,
        canUseSimilarityInLibrary: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Off')),
      isSemantics(
        label: 'Off\nSongs play in the list\'s own order.',
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Songs play in random order.')),
      isSemantics(isSelected: false),
    );
    handle.dispose();
  });
}
