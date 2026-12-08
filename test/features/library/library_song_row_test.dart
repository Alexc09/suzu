import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/features/library/library_song_row.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

/// A 1x1 picture.
const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

class _SlowCovers extends FakeLibraryService {
  _SlowCovers() : super(isPermissionGranted: true);

  final Completer<Uint8List?> cover = Completer();

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) => cover.future;
}

void main() {
  testWidgets('a cover that arrives rebuilds the cover, not the row', (tester) async {
    final library = _SlowCovers();
    const song = LibrarySong(
      id: 1,
      mediaStoreId: 1,
      title: 'Paper Lanterns',
      artist: 'Made-up Band',
      album: '',
      relativePath: 'Music/',
      durationMs: 1000,
      dateAddedSec: 0,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryServiceProvider.overrideWithValue(library),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
        ],
        child: MaterialApp(
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: LibrarySongRow(song: song, onMore: () {})),
        ),
      ),
    );
    await tester.pump();

    final rebuilt = <Type>[];
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget.runtimeType);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    library.cover.complete(base64Decode(_png));
    await tester.pump();
    await tester.pump();
    debugOnRebuildDirtyWidget = null;

    expect(tester.widget<SongCover>(find.byType(SongCover)).art.artworkBytes, isNotNull);
    expect(rebuilt, contains(SongCover));
    expect(rebuilt, isNot(contains(SongRow)));
    expect(rebuilt, isNot(contains(IconButton)));
  });
}
