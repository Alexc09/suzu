import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/search/search_blocks.dart';
import 'package:music_player/features/search/search_filter_row.dart';

import '../../core/ui_test_kit.dart';

/// The row of filter buttons (design tonal-chrome-search.css): 44 high, 8 above and 4 below, and
/// always one button cut off by the edge of the screen.
void main() {
  setUpAll(loadAppFonts);

  const japanese = SearchBlockKey(SearchBlockKind.language, 'ja');
  const korean = SearchBlockKey(SearchBlockKind.language, 'ko');
  const pop = SearchBlockKey(SearchBlockKind.style, 'Pop---J-pop');
  const party = SearchBlockKey(SearchBlockKind.mood, 'party');
  const names = ['Voice', 'Style', 'Language', 'Mood', 'Instruments'];

  Future<void> show(
    WidgetTester tester, {
    required List<SearchBlockKey> picked,
    double width = 360,
    double textScale = 1,
    ValueChanged<SearchBlockKind>? onOpen,
  }) async {
    usePhoneWindow(tester, size: Size(width, 800));
    await tester.pumpWidget(
      themedApp(
        Align(
          alignment: Alignment.topLeft,
          child: SearchFilterRow(
            blocks: picked.fold(const [], addSearchBlock),
            onOpen: onOpen ?? (_) {},
          ),
        ),
        textScale: textScale,
      ),
    );
  }

  Rect button(WidgetTester tester, String name) =>
      tester.getRect(find.ancestor(of: find.text(name), matching: find.byType(Material)).first);

  testWidgets('with nothing picked the buttons have the design\'s sizes', (tester) async {
    await show(tester, picked: const []);
    expect(tester.getSize(find.byType(SearchFilterRow)).height, 8 + 44 + 4);
    final voice = button(tester, 'Voice');
    expect((voice.left, voice.top, voice.height), (16, 8, 44));
    expect(tester.getRect(find.text('Voice')).left - voice.left, 16);
    expect(button(tester, 'Style').left - voice.right, 8);
    await expectAccessibleTapTargets(tester);
  });

  for (final width in [320.0, 360.0, 384.0, 393.0, 411.4, 432.0]) {
    for (final picked in [
      const <SearchBlockKey>[],
      const [japanese],
      const [SearchBlockKey.vocals, pop, japanese],
      const [SearchBlockKey.vocals, pop, japanese, korean, party],
    ]) {
      testWidgets('one button is cut off at $width with ${picked.length} picked', (tester) async {
        await show(tester, picked: picked, width: width);
        final cut = names
            .map((name) => button(tester, name))
            .where((rect) => rect.left < width - 14 && rect.right > width + 14);
        expect(cut, hasLength(1));
      });
    }
  }

  testWidgets('a wide screen shows every button with the normal spacing', (tester) async {
    await show(tester, picked: const [], width: 900);
    expect(button(tester, 'Instruments').right, lessThan(900));
    expect(button(tester, 'Style').left - button(tester, 'Voice').right, 8);
  });

  testWidgets('a button says how many are picked and opens its kind, also at 200% text', (
    tester,
  ) async {
    final opened = <SearchBlockKind>[];
    await show(tester, picked: const [japanese, korean], textScale: 2, onOpen: opened.add);
    expect(find.text('2'), findsOneWidget);
    await tester.ensureVisible(find.text('Language'));
    await tester.tap(find.bySemanticsLabel('Language, 2 picked'));
    expect(opened, [SearchBlockKind.language]);
    expect(tester.takeException(), isNull);
  });
}
