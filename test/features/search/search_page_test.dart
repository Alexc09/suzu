import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/search/search_view_model.dart';

import '../../core/ui_test_kit.dart';
import '../playlists/playlist_test_kit.dart';
import 'search_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets(
      'Search before typing, results, and no results (${variant.name})',
      (tester) async {
        usePhoneWindow(tester);
        final (db, songIds) =
            await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
        await tester.runAsync(() => seedLabels(db, songIds));
        await tester.pumpWidget(
          pageApp(
            db,
            const SearchPage(),
            overrides: [
              searchIndexBuilderProvider.overrideWithValue(buildIndexNow),
            ],
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await settle(tester);
        expect(find.text('Recent searches'), findsOneWidget);
        expect(find.text('Browse by'), findsOneWidget);
        expect(
          find.text('Japanese'),
          findsOneWidget,
          reason: 'language filter chip',
        );
        await expectAccessibleTapTargets(tester);

        await tester.enterText(find.byType(TextField), 'lantern');
        await settle(tester);
        expect(find.text('Songs'), findsOneWidget);
        expect(find.text('Albums'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'zzzz');
        await settle(tester);
        expect(find.text("No results for 'zzzz'"), findsOneWidget);
        await expectAccessibleTapTargets(tester);
        expect(tester.takeException(), isNull);
        await closeDatabase(tester, db);
      },
    );
  }
}
