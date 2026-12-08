import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/look_section.dart';
import 'package:music_player/features/settings/theme_sheet.dart';

import '../../core/ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets('Look: Theme, the switch and App language, icons in line, ${variant.name}', (
      tester,
    ) async {
      usePhoneWindow(tester, size: const Size(360, 800));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore())],
          child: themedApp(
            const SingleChildScrollView(child: LookSection()),
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widgetList<OptionRow>(find.byType(OptionRow)).map((row) => row.title),
        ['Theme', 'Colours follow the song', 'App language'],
      );
      final tiles = find.byType(OptionIconTile);
      expect({for (var i = 0; i < 3; i++) tester.getRect(tiles.at(i)).left}, hasLength(1));
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('the Theme sheet fits a narrow phone, ${variant.name}', (tester) async {
      usePhoneWindow(tester, size: const Size(360, 800));
      await tester.pumpWidget(
        themedApp(
          ThemeSheet(current: AppThemeChoice.sky, onPicked: (_) {}),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OptionRow), findsNWidgets(AppThemeChoice.values.length));
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });
  }
}
