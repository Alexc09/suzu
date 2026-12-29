import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/list_scrollbar.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/library_seams.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/features/playlists/playlist_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

const int _songCount = 1200;

String _title(int number) => number.isEven
    ? 'Lantern ${'$number'.padLeft(4, '0')}'
    : 'Lantern ${'$number'.padLeft(4, '0')} and the Quiet Harbour of the Evening Tide';

/// Counts the covers that are asked for.
class _CountingLibrary extends FakeLibraryService {
  _CountingLibrary() : super(isPermissionGranted: true);

  final Set<int> asked = {};

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) {
    asked.add(mediaStoreId);
    return super.loadArtwork(mediaStoreId, sizePx);
  }
}

/// The scrollbar on real pages: one drag of its thumb goes from the first song to the last.
void main() {
  late AppDatabase db;
  late _CountingLibrary library;
  late List<int> ids;

  setUpAll(loadAppFonts);
  setUp(() async {
    db = inMemoryDatabase();
    library = _CountingLibrary();
    ids = await seedSongs(db, [
      for (var i = 1; i <= _songCount; i++)
        scannedSong(i, title: _title(i), artist: 'Made-up Band', album: 'Night Market'),
    ]);
  });
  tearDown(() => db.close());

  Widget app(Widget page) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(library),
      playerServiceProvider.overrideWithValue(FakePlayerService()),
      librarySongActionsProvider.overrideWithValue(const LibrarySongActions()),
    ],
    child: themedApp(page),
  );

  Future<void> dragThumbToEnd(WidgetTester tester) async {
    usePhoneWindow(tester);
    // The library sorts its songs in an isolate.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 1));
    }
    expect(find.byType(SongRow), findsWidgets);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -60));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    library.asked.clear();
    final barHeight = MediaQuery.paddingOf(tester.element(find.byType(ListScrollbar))).top;
    final finger = await tester.startGesture(Offset(phoneSize.width - 12, barHeight + 24));
    await tester.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < 60; i++) {
      await finger.moveBy(const Offset(0, 14));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await tester.pumpAndSettle();
  }

  void expectLastSong() {
    expect(find.text(_title(_songCount)), findsOneWidget);
    // Rows that rushed by did not ask for their pictures; those that stayed did.
    expect(library.asked, contains(_songCount));
    expect(library.asked.length, lessThan(60));
  }

  testWidgets('Library, Songs', (tester) async {
    await tester.pumpWidget(app(const LibraryPage()));
    await dragThumbToEnd(tester);
    expectLastSong();
  });

  testWidgets('an album', (tester) async {
    final group = SongGroup(name: 'Night Market', songIds: ids);
    await tester.pumpWidget(
      app(SongListPage(title: 'Night Market', group: group, kind: SongListKind.album)),
    );
    await dragThumbToEnd(tester);
    expectLastSong();
  });

  testWidgets('a playlist', (tester) async {
    final playlists = PlaylistRepository(db, DateTime.now);
    final id = await playlists.create('Evening');
    await playlists.addSongs(id, ids);
    await tester.pumpWidget(app(PlaylistPage(playlistId: id)));
    await dragThumbToEnd(tester);
    expectLastSong();
  });
}
