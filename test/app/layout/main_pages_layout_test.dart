import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/navigation/shell_routes.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/features/home/home_page.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// Home, Library, Playlists, Search and Settings hold their words in every language, at normal and
/// at large text.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('Home', (tester) async {
    await pumpLayoutApp(tester);
    await expectLayoutHolds(tester, 'Home');
  });

  for (final name in ['Library', 'Playlists']) {
    testWidgets(name, (tester) async {
      await pumpLayoutApp(tester);
      await tapLayout(
        tester,
        find.descendant(of: find.byType(AppBottomNav), matching: find.text(name)),
      );
      await expectLayoutHolds(tester, name);
    });
  }

  for (final (name, route) in [
    ('Search', ShellRoutes.search),
    ('Settings', ShellRoutes.settings),
  ]) {
    testWidgets(name, (tester) async {
      await pumpLayoutApp(tester);
      Navigator.of(tester.element(find.byType(HomePage))).pushNamed(route);
      await settleLayout(tester);
      await expectLayoutHolds(tester, name);
    });
  }
}
