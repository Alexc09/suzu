import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/clock.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/data/settings/now_playing_add_target_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/playlists/add_to_playlist_sheet.dart';

import '../../core/ui_test_kit.dart';
import 'playlist_test_kit.dart';

/// "Add to playlist" remembers the last pick for the Now playing Add button (settings key
/// `nowPlaying.addPlaylistId`) and says which row it is: "Last used · " before the row's song
/// count (design tonal-export.js `openAdd` with favSub; design review B07).
void main() {
  setUpAll(loadAppFonts);

  // Favourites and Study are empty in the seed.
  const hint = 'Last used · No songs yet';
  const key = NowPlayingAddTargetStore.key;

  Future<(AppDatabase, List<int>, int)> seed(WidgetTester tester) async {
    final (db, songIds) = await tester.runAsync(seededDatabase) as (AppDatabase, List<int>);
    final id = await tester.runAsync(() => PlaylistRepository(db, systemClock).create('Study'));
    return (db, songIds, id!);
  }

  Future<void> open(
    WidgetTester tester,
    AppDatabase db,
    int songId,
    InMemorySettingsStore store,
  ) async {
    await tester.pumpWidget(
      pageApp(
        db,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showAddToPlaylistSheet(context, songId: songId, songTitle: 'Paper Lanterns'),
            child: const Text('open'),
          ),
        ),
        overrides: [sharedSettingsStoreProvider.overrideWithValue(store)],
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    await settle(tester);
  }

  testWidgets('nothing saved: the Favourites row is the last used one', (tester) async {
    usePhoneWindow(tester);
    final (db, songIds, _) = await seed(tester);
    await open(tester, db, songIds[0], InMemorySettingsStore());
    expect(find.text(hint), findsOneWidget);
    await closeDatabase(tester, db);
  });

  testWidgets('a saved playlist is the last used one, not Favourites', (tester) async {
    usePhoneWindow(tester);
    final (db, songIds, playlistId) = await seed(tester);
    await open(tester, db, songIds[0], InMemorySettingsStore({key: playlistId}));
    expect(
      find.descendant(
        of: find.ancestor(of: find.text('Study'), matching: find.byType(InkWell)).first,
        matching: find.text(hint),
      ),
      findsOneWidget,
    );
    expect(find.text(hint), findsOneWidget);
    await closeDatabase(tester, db);
  });

  testWidgets('adding to a playlist saves it; adding to Favourites removes the key', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final (db, songIds, playlistId) = await seed(tester);
    final store = InMemorySettingsStore();
    await open(tester, db, songIds[0], store);
    await tester.tap(find.text('Study'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await settle(tester);
    expect(store.saved[key], playlistId);

    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await settle(tester);
    await settle(tester);
    await tester.tap(find.text('Favourites'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await settle(tester);
    expect(store.saved.containsKey(key), isFalse);
    await closeDatabase(tester, db);
  });
}
