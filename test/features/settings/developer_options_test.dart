import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/developer_options_page.dart';

import '../../core/ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final (:name, :brightness, :textScale) in themeVariants) {
    testWidgets('Chords is off until it is switched on, $name', (tester) async {
      usePhoneWindow(tester);
      final store = InMemorySettingsStore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedSettingsStoreProvider.overrideWithValue(store)],
          child: themedApp(
            const DeveloperOptionsPage(),
            brightness: brightness,
            textScale: textScale,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(DeveloperOptionsPage)),
      );
      expect(container.read(chordsSettingsProvider).isOn, isFalse);
      await expectAccessibleTapTargets(tester);
      await tester.tap(find.text('Chords'));
      await tester.pumpAndSettle();
      expect(container.read(chordsSettingsProvider).isOn, isTrue);
      expect((await store.read())['chords.isOn'], isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
