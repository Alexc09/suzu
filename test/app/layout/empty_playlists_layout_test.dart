import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/features/playlists/playlist_routes.dart';
import 'package:music_player/features/playlists/smart/smart_navigation.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// The picture at the top of an empty playlist: at large text its icon gives way to the name.
void main() {
  setUpAll(loadAppFonts);

  const longName = 'Made-up list for a long evening at home';

  /// The large icon in the picture, null when it is out of sight.
  Rect? iconInPicture(WidgetTester tester, IconData icon) {
    final rects = find
        .byWidgetPredicate((widget) => widget is Icon && widget.icon == icon && widget.size == 84)
        .evaluate()
        .map((element) => tester.getRect(find.byElementPredicate((e) => e == element)));
    final rect = rects.single;
    return rect.bottom <= 0 ? null : rect;
  }

  Rect nameInPicture(WidgetTester tester, String name) => tester.getRect(
    find.byWidgetPredicate(
      (widget) => widget is Text && widget.data == name && widget.style?.fontSize == 32,
    ),
  );

  testWidgets('an empty playlist: the icon and its name', (tester) async {
    await pumpLayoutApp(tester);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final playlists = containerOf(tester).read(playlistRepositoryProvider);
    for (final name in ['Made-up', longName]) {
      final id = (await tester.runAsync(() => playlists.createWithSongs(name, const [])))!;
      await openLayout(tester, (context) => openPlaylistPage(context, id));

      expect(iconInPicture(tester, AppIcons.queueMusic)!.top, 110);

      tester.platformDispatcher.textScaleFactorTestValue = largeTextScale;
      await settleLayout(tester);
      final icon = iconInPicture(tester, AppIcons.queueMusic);
      if (name == longName) {
        expect(icon, isNull);
      } else {
        expect(icon!.bottom, lessThan(nameInPicture(tester, name).top));
      }
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      Navigator.of(tester.element(find.byType(PlaylistPage))).pop();
      await settleLayout(tester);
    }
  });

  testWidgets('an empty smart playlist', (tester) async {
    await pumpLayoutApp(
      tester,
      seedMore: (db, _) async {
        final container = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
        await container.read(smartPlaylistRepositoryProvider).create(longName, [
          SmartRule.start(SmartField.artist).copyWith(values: ['Nobody']),
        ]);
        container.dispose();
      },
    );
    final id = (await tester.runAsync(
      () => containerOf(tester).read(smartPlaylistRepositoryProvider).all(),
    ))!.single.id;
    await openLayout(tester, (context) => openSmartPlaylistPage(context, id));
    await expectLayoutHolds(tester, 'An empty smart playlist');
  });
}
