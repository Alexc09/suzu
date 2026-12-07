import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/home/home_rows_visibility.dart';

void main() {
  test('collapsed rows stay after a restart; a hidden "More like" row comes back', () async {
    final saved = InMemorySettingsStore();
    ProviderContainer start() {
      final c = ProviderContainer(
        overrides: [sharedSettingsStoreProvider.overrideWithValue(saved)],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = start();
    final rows = first.read(homeRowsVisibilityProvider.notifier);
    rows.setMoreLikeHidden(isHidden: true);
    expect(first.read(homeRowsVisibilityProvider).isMoreLikeHidden, isTrue);
    await rows.toggleCollapsed(HomeRowKeys.mix(2));

    final second = start();
    second.read(homeRowsVisibilityProvider);
    await pumpEventQueue();
    final restored = second.read(homeRowsVisibilityProvider);
    expect(restored.isMoreLikeHidden, isFalse);
    expect(restored.collapsedRows, {HomeRowKeys.mix(2)});
  });
}
