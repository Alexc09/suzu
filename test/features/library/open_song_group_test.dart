import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/features/library/library_providers.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

LibrarySong _song(int id) => LibrarySong(
  id: id,
  mediaStoreId: id,
  title: 'Made-up song $id',
  artist: 'Made-up Band',
  album: 'Night Market',
  relativePath: 'Music/Test/',
  durationMs: 180000,
  dateAddedSec: 0,
);

/// Go to album / Go to artist read the library's groups once, with nothing else listening.
void main() {
  late AppDatabase db;

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  testWidgets('the songs changing while the groups load still opens the album', (tester) async {
    usePhoneWindow(tester);
    final songs = StreamController<List<LibrarySong>>();
    addTearDown(() => unawaited(songs.close()));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          librarySongsProvider.overrideWith((ref) => songs.stream),
        ],
        child: themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openSongGroup(context, SongListKind.album, 'Night Market'),
              child: const Text('Go to album'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Go to album'));
    songs.add([_song(1), _song(2), _song(3)]);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    songs.add([_song(1), _song(2)]); // A song deleted while the groups load.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(SongListPage), findsOneWidget);
  });
}
