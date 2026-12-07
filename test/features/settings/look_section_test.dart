import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/look_section.dart';

import '../../core/ui_test_kit.dart';

/// The chosen colour theme's tile wrapped "Candy" onto two lines on a Galaxy S23 (411 dp wide),
/// because the check mark took space (2026-12-06).
void main() {
  setUpAll(loadAppFonts);

  const themeNames = {
    AppColorTheme.tonal: 'Tonal',
    AppColorTheme.candy: 'Candy',
    AppColorTheme.sky: 'Sky',
    AppColorTheme.cloud: 'Cloud',
  };

  /// The number of lines [name] takes in its tile.
  int linesOf(WidgetTester tester, String name) {
    final paragraph = tester.renderObject<RenderParagraph>(find.text(name));
    final oneLine = TextPainter(
      text: paragraph.text,
      textDirection: TextDirection.ltr,
      textScaler: paragraph.textScaler,
      maxLines: 1,
    )..layout();
    addTearDown(oneLine.dispose);
    return (paragraph.size.height / oneLine.height).round();
  }

  testWidgets('the Colour theme row has an icon tile in line with the others', (tester) async {
    usePhoneWindow(tester, size: const Size(360, 800));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore())],
        child: themedApp(const SingleChildScrollView(child: LookSection())),
      ),
    );
    await tester.pumpAndSettle();
    final tiles = find.byType(OptionIconTile);
    expect(tiles, findsNWidgets(3));
    expect(tester.getSize(tiles.at(1)), const Size.square(40));
    expect(tester.getRect(tiles.at(1)).left, tester.getRect(tiles.first).left);
  });

  // A Galaxy S23 at its default and at a larger screen zoom; 1.25× is the biggest text that
  // still shows the four tiles side by side (a stand-in for a longer translated name).
  for (final widthDp in [411.0, 360.0]) {
    for (final textScale in [1.0, 1.25]) {
      for (final chosen in AppColorTheme.values) {
        testWidgets('every tile name is one line with ${chosen.name} chosen, $widthDp dp wide, '
            '$textScale× text', (tester) async {
          usePhoneWindow(tester, size: Size(widthDp, 882));
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                sharedSettingsStoreProvider.overrideWithValue(
                  InMemorySettingsStore({'colorTheme': chosen.name}),
                ),
              ],
              child: themedApp(
                const Scaffold(body: SingleChildScrollView(child: LookSection())),
                textScale: textScale,
              ),
            ),
          );
          await tester.pumpAndSettle();
          for (final name in themeNames.values) {
            expect(linesOf(tester, name), 1, reason: '"$name" with ${chosen.name} chosen');
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
