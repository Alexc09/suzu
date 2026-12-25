import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/repositories/smart_playlist_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/features/playlists/playlists_page.dart';
import 'package:music_player/features/playlists/smart/smart_builder_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// Rename from the page's ⋮, and its Undo once the page is closed.
void main() {
  late AppDatabase db;
  late PlaylistRepository playlists;

  setUpAll(loadAppFonts);

  Future<List<String>> names(WidgetTester tester) async =>
      (await tester.runAsync(() => playlists.allNames()))!;

  /// Lets the database and the smart playlists' background work (isolates) finish.
  Future<void> settleData(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openPage(WidgetTester tester, {bool isSmart = false}) async {
    usePhoneWindow(tester);
    await tester.runAsync(() async {
      (db, _) = await seededDatabase();
      playlists = PlaylistRepository(db, systemClock);
      if (isSmart) {
        await SmartPlaylistRepository(
          db,
          systemClock,
          SongFactsRepository(db, const LabelTuning(), const SongTagTuning()),
          const PlayTuning(),
        ).create('Road trip', const [
          SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Made-Up Band']),
        ]);
      } else {
        await playlists.create('Road trip');
      }
    });
    await tester.pumpWidget(
      pageApp(
        db,
        // As in the app: the message's Scaffold is under every page.
        Scaffold(
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => const PlaylistsPage()),
          ),
        ),
        overrides: [
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          aiEnabledProvider.overrideWithValue(true),
          isAnalysisRunningProvider.overrideWithValue(false),
        ],
      ),
    );
    await settleData(tester);
    // The smart playlists are at the end.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await settleData(tester);
    await tester.tap(find.text('Road trip'));
    await settleData(tester);
  }

  Future<void> rename(WidgetTester tester, String name, {String button = 'Rename'}) async {
    await tester.tap(find.byTooltip('More options'));
    await settleData(tester);
    await tester.tap(find.text('Rename'));
    await settleData(tester);
    await tester.enterText(find.byType(TextField), name);
    await tester.pump();
    await tester.tap(find.text(button).last);
    await settleData(tester);
  }

  Future<void> closePage(WidgetTester tester) async {
    final page = find.byTooltip('More options');
    Navigator.of(tester.element(page.first)).pop();
    await settleData(tester);
    expect(find.byType(PlaylistPage), findsNothing);
  }

  testWidgets('Undo gives the old name back, also with the page closed', (tester) async {
    await openPage(tester);
    await rename(tester, 'Evening walk');
    expect(await names(tester), ['Evening walk']);
    expect(find.text('Renamed to “Evening walk”'), findsOneWidget);
    await closePage(tester);
    await tester.tap(find.text('Undo'));
    await settleData(tester);
    expect(await names(tester), ['Road trip']);
    await closeDatabase(tester, db);
  });

  testWidgets('the same name again: no message', (tester) async {
    await openPage(tester);
    await rename(tester, 'Road trip');
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Undo'), findsNothing);
    await closeDatabase(tester, db);
  });

  testWidgets('Undo says so when another playlist has the old name by now, page closed', (
    tester,
  ) async {
    await openPage(tester);
    await rename(tester, 'Evening walk');
    await tester.runAsync(() => playlists.create('Road trip'));
    await closePage(tester);
    await tester.tap(find.text('Undo'));
    await settleData(tester);
    expect(find.text('Couldn’t undo. Another playlist is called “Road trip” now.'), findsOneWidget);
    expect(await names(tester), unorderedEquals(['Evening walk', 'Road trip']));
    await closeDatabase(tester, db);
  });

  testWidgets('a smart playlist: Undo gives the old name back, with the page closed', (
    tester,
  ) async {
    await openPage(tester, isSmart: true);
    await rename(tester, 'Evening walk', button: 'Save changes');
    expect(find.byType(SmartBuilderPage), findsNothing);
    expect(await names(tester), ['Evening walk']);
    await closePage(tester);
    await tester.tap(find.text('Undo'));
    await settleData(tester);
    expect(await names(tester), ['Road trip']);
    await closeDatabase(tester, db);
  });
}
