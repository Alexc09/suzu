import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/shuffle/shuffle_sheet.dart';
import 'package:music_player/core/shuffle/shuffle_kind_icon.dart';
import 'package:music_player/core/shuffle/similarity_check.dart';
import 'package:music_player/core/widgets/pill_button.dart';

import '../ui_test_kit.dart';

const _allAnalysed = SimilarityCheck(
  isAiOn: true,
  libraryAnalysedCount: 40,
  analysedCount: 6,
  songCount: 6,
);

void main() {
  setUpAll(loadAppFonts);

  late List<ShuffleKind> confirmed;
  setUp(() => confirmed = []);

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
          child: ShuffleSheet(options: options, onConfirmed: confirmed.add),
        ),
        brightness: brightness,
        textScale: textScale,
      ),
    );
    await tester.pumpAndSettle();
  }

  const fromPlaylist = ShuffleSheetOptions(
    place: ShuffleSheetPlace.listPage,
    listName: 'Late night',
    songCount: 6,
    similarity: _allAnalysed,
  );

  const fromNowPlaying = ShuffleSheetOptions(
    place: ShuffleSheetPlace.playing,
    listName: 'Late night',
    songCount: 6,
    currentKind: ShuffleKind.random,
    similarity: _allAnalysed,
  );

  for (final variant in themeVariants) {
    testWidgets('the sheet from Now playing in ${variant.name}', (tester) async {
      await show(
        tester,
        fromNowPlaying,
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(find.text('Shuffle'), findsWidgets);
      expect(find.text('Playing from Late night. Changes what plays next.'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      expect(find.text('Songs play in list order'), findsOneWidget);
      expect(find.text('Random order'), findsOneWidget);
      expect(find.text('Shuffle by similarity'), findsOneWidget);
      expect(
        find.text(
          'Each next song sounds like the one before. Same matching as More '
          'like this.',
        ),
        findsOneWidget,
      );
      expect(find.text('Shuffles the 6 songs in Late night'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('This playlist'), findsNothing, reason: 'no scope');
      expect(find.text('Whole library'), findsNothing, reason: 'no scope');
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('the sheet from a list page in ${variant.name}', (tester) async {
      await show(
        tester,
        fromPlaylist,
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(find.text('Start Late night in a new order.'), findsOneWidget);
      expect(find.text('Off'), findsNothing, reason: 'a page offers no Off');
      expect(find.text('Play'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('from a page, Shuffle is picked and Play confirms the pick', (tester) async {
    await show(tester, fromPlaylist);
    await tester.tap(find.text('Play'));
    await tester.tap(find.text('Shuffle by similarity'));
    await tester.pumpAndSettle();
    expect(confirmed, [ShuffleKind.random], reason: 'a row only picks');
    await tester.tap(find.text('Play'));
    expect(confirmed, [ShuffleKind.random, ShuffleKind.similarity]);
  });

  testWidgets('from Now playing, the kind that is on is picked; Off hides '
      'the note', (tester) async {
    await show(
      tester,
      const ShuffleSheetOptions(
        place: ShuffleSheetPlace.playing,
        listName: 'Late night',
        songCount: 6,
        currentKind: ShuffleKind.similarity,
        similarity: _allAnalysed,
      ),
    );
    expect(
      tester.widget<RadioGroup<ShuffleKind>>(find.byType(RadioGroup<ShuffleKind>)).groupValue,
      ShuffleKind.similarity,
    );
    await tester.tap(find.text('Off'));
    await tester.pumpAndSettle();
    expect(find.text('Shuffles the 6 songs in Late night'), findsNothing);
    await tester.tap(find.text('Done'));
    expect(confirmed, [ShuffleKind.off]);
  });

  testWidgets('from the Queue with shuffle off, Off is picked and Done keeps '
      'it off', (tester) async {
    await show(
      tester,
      const ShuffleSheetOptions(
        place: ShuffleSheetPlace.playing,
        listName: 'Late night',
        songCount: 6,
        similarity: _allAnalysed,
      ),
    );
    expect(
      tester.widget<RadioGroup<ShuffleKind>>(find.byType(RadioGroup<ShuffleKind>)).groupValue,
      ShuffleKind.off,
    );
    await tester.tap(find.text('Done'));
    expect(confirmed, [ShuffleKind.off]);
  });

  testWidgets('a whole-library shuffle says so in the note', (tester) async {
    await show(
      tester,
      const ShuffleSheetOptions(
        place: ShuffleSheetPlace.listPage,
        listName: 'Whole library',
        songCount: 646,
        isWholeLibrary: true,
        similarity: _allAnalysed,
      ),
    );
    expect(find.text('Shuffles all 646 songs'), findsOneWidget);
    expect(find.text('Shuffle the whole library.'), findsOneWidget);
    expect(find.textContaining('Start Whole library'), findsNothing);
  });

  testWidgets('a list of one song says "the 1 song"', (tester) async {
    await show(
      tester,
      const ShuffleSheetOptions(
        place: ShuffleSheetPlace.listPage,
        listName: 'Late night',
        songCount: 1,
        similarity: _allAnalysed,
      ),
    );
    expect(find.text('Shuffles the 1 song in Late night'), findsOneWidget);
  });

  testWidgets('some songs analysed: the similarity row says how many', (tester) async {
    await show(
      tester,
      const ShuffleSheetOptions(
        place: ShuffleSheetPlace.listPage,
        listName: 'Whole library',
        songCount: 646,
        isWholeLibrary: true,
        similarity: SimilarityCheck(
          isAiOn: true,
          libraryAnalysedCount: 212,
          analysedCount: 212,
          songCount: 646,
        ),
      ),
    );
    expect(
      find.text(
        'Each next song sounds like the one before. Same matching as More '
        'like this. 212 of 646 songs are analysed so far. The rest play '
        'after them, in random order.',
      ),
      findsOneWidget,
    );
  });

  for (final (name, check, reason) in [
    (
      'AI features off',
      const SimilarityCheck(
        isAiOn: false,
        libraryAnalysedCount: 40,
        analysedCount: 6,
        songCount: 6,
      ),
      'Needs AI features. They are off in Settings.',
    ),
    (
      'no song analysed',
      const SimilarityCheck(isAiOn: true, libraryAnalysedCount: 0, analysedCount: 0, songCount: 6),
      'Needs song analysis. No songs are analysed yet. Import saved tags in '
          'Settings.',
    ),
    (
      'none of the list analysed',
      const SimilarityCheck(isAiOn: true, libraryAnalysedCount: 40, analysedCount: 0, songCount: 6),
      'None of these songs are analysed yet.',
    ),
  ]) {
    testWidgets('$name: similarity can\'t be picked and says why', (tester) async {
      final handle = tester.ensureSemantics();
      await show(
        tester,
        ShuffleSheetOptions(
          place: ShuffleSheetPlace.playing,
          listName: 'Late night',
          songCount: 6,
          currentKind: ShuffleKind.similarity,
          similarity: check,
        ),
      );
      expect(find.text(reason), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Shuffle by similarity')),
        isSemantics(isEnabled: false, hasEnabledState: true),
      );
      await tester.tap(find.text('Shuffle by similarity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      expect(confirmed, [
        ShuffleKind.random,
      ], reason: 'similarity was on but can\'t run: Shuffle is picked');
      handle.dispose();
    });
  }

  testWidgets('rows read as a radio group with the picked one checked', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester, fromNowPlaying);
    expect(
      tester.getSemantics(find.text('Shuffle').last),
      isSemantics(
        label: 'Shuffle\nRandom order',
        isChecked: true,
        hasCheckedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
        isEnabled: true,
        hasEnabledState: true,
        isFocusable: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Off')),
      isSemantics(
        label: 'Off\nSongs play in list order',
        isChecked: false,
        hasCheckedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
        isEnabled: true,
        hasEnabledState: true,
        isFocusable: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('Shuffle and Shuffle by similarity icons are primary even when not picked; '
      'Off is muted', (tester) async {
    await show(
      tester,
      const ShuffleSheetOptions(
        place: ShuffleSheetPlace.playing,
        listName: 'Late night',
        songCount: 6,
        similarity: _allAnalysed,
      ),
    );
    final colors = Theme.of(tester.element(find.byType(ShuffleSheet))).colorScheme;
    Color? iconColor(ShuffleKind kind) => IconTheme.of(
      tester.element(find.byWidgetPredicate((w) => w is ShuffleKindIcon && w.kind == kind)),
    ).color;
    final picked = tester.widget<RadioGroup<ShuffleKind>>(find.byType(RadioGroup<ShuffleKind>));
    for (final kind in ShuffleKind.values) {
      expect(
        iconColor(kind),
        kind == picked.groupValue ? colors.onPrimary : colors.onSecondaryContainer,
      );
    }
  });

  testWidgets('Done fills the width inside 16 dp sides; the tiles start 20 dp in', (tester) async {
    await show(tester, fromNowPlaying);
    final sheet = tester.getRect(find.byType(ShuffleSheet));
    final button = tester.getRect(find.byType(PillButton));
    expect(button.left - sheet.left, 16);
    expect(sheet.right - button.right, 16);
    final offIcon = find.byWidgetPredicate((w) => w is ShuffleKindIcon && w.kind == ShuffleKind.off);
    // 8 beside the list, 12 in the row, 8 inside the tile.
    expect(tester.getRect(offIcon).left - sheet.left, 28);
  });

  testWidgets('tapping the greyed similarity row says why in a pop-up over the sheet', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showShuffleSheet(
                context,
                const ShuffleSheetOptions(
                  place: ShuffleSheetPlace.playing,
                  listName: 'Late night',
                  songCount: 6,
                  similarity: SimilarityCheck(
                    isAiOn: false,
                    libraryAnalysedCount: 40,
                    analysedCount: 6,
                    songCount: 6,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    const reason = 'Needs AI features. They are off in Settings.';
    expect(find.text(reason), findsOneWidget);

    await tester.tap(find.text('Shuffle by similarity'));
    await tester.pumpAndSettle();
    final snack = find.descendant(of: find.byType(SnackBar), matching: find.text(reason));
    expect(snack, findsOneWidget);
    // The page's own Scaffold sits under the sheet; this pop-up has its own, above the sheet.
    final page = find.ancestor(of: find.text('open'), matching: find.byType(Scaffold));
    expect(find.descendant(of: page, matching: snack), findsNothing);
    expect(
      tester.element(snack).findAncestorWidgetOfExactType<Scaffold>()!.backgroundColor,
      Colors.transparent,
    );
    final screenHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(tester.getRect(snack).bottom, lessThan(screenHeight));

    // Nothing was picked; closing the sheet takes the pop-up with it.
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(ShuffleSheet), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });
}
