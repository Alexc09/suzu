import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/song_lyrics_service.dart';
import '../providers.dart';
import 'lrclib_client.dart';
import 'lyric_shifts.dart';
import 'lyrics_cache.dart';
import 'lyrics_config.dart';
import 'lyrics_http.dart';
import 'lyrics_repository.dart';
import 'lyrics_settings.dart';

/// Reads lyrics files and tags on the phone. lib/app must override it with the platform's
/// `songLyricsServiceProvider` (tests with a `FakeSongLyricsService`). It has no default on
/// purpose: a silent fake would hide missing wiring.
final lyricsFilesServiceProvider = Provider<SongLyricsService>(
  (ref) => throw UnimplementedError(
    'lyricsFilesServiceProvider is not wired: override it in lib/app with '
    'songLyricsServiceProvider.',
  ),
);

/// What the phone holds for one song (media id, path), for the tag editor's lyrics field.
final songLyricsFilesProvider = FutureProvider.autoDispose.family<SongLyricsFiles, (int, String)>((
  ref,
  song,
) {
  final (mediaStoreId, path) = song;
  return ref.watch(lyricsFilesServiceProvider).readLyrics(mediaStoreId: mediaStoreId, path: path);
});

/// assets/config/lyrics.json, read once per app run. Tests override it.
final lyricsConfigProvider = FutureProvider<LyricsConfig>((ref) => loadLyricsConfig(rootBundle));

/// The only network client: LRCLIB lyrics lookups. Tests override it with a fake.
final lyricsHttpProvider = FutureProvider<LyricsHttp>((ref) async {
  final config = await ref.watch(lyricsConfigProvider.future);
  final http = IoLyricsHttp(connectTimeout: Duration(milliseconds: config.lrclib.connectTimeoutMs));
  ref.onDispose(http.close);
  return http;
});

/// Where saved online lyrics go. Tests override it with a temporary folder.
final lyricsCacheFolderProvider = Provider<Future<Directory> Function()>(
  (ref) => defaultLyricsCacheFolder,
);

/// One cache per app run, so its in-memory list of lines for Search stays current.
final lyricsCacheProvider = FutureProvider<LyricsCache>((ref) async {
  final config = await ref.watch(lyricsConfigProvider.future);
  return LyricsCache(
    folder: ref.watch(lyricsCacheFolderProvider),
    clock: ref.watch(clockProvider),
    config: config.cache,
    gaps: config.gaps,
  );
});

/// One client per app run, so its one-at-a-time queue and waits cover every lookup.
final lrclibClientProvider = FutureProvider<LrclibClient>((ref) async {
  final config = await ref.watch(lyricsConfigProvider.future);
  return LrclibClient(
    await ref.watch(lyricsHttpProvider.future),
    config: config.lrclib,
    titles: config.titles,
    clock: ref.watch(clockProvider),
  );
});

final lyricShiftsProvider = Provider<LyricShifts>(
  (ref) => LyricShifts(ref.watch(databaseProvider), ref.watch(lyricsFilesServiceProvider)),
);

final lyricsRepositoryProvider = FutureProvider<LyricsRepository>((ref) async {
  final config = await ref.watch(lyricsConfigProvider.future);
  final settingsStore = ref.watch(lyricsSettingsStoreProvider);
  return LyricsRepository(
    files: ref.watch(lyricsFilesServiceProvider),
    cache: await ref.watch(lyricsCacheProvider.future),
    lrclib: await ref.watch(lrclibClientProvider.future),
    // Read from the saved settings each time, so a switch turned off a moment ago is obeyed.
    isOnlineLookupOn: () async => (await settingsStore.read()).isOnlineLookupOn,
    shifts: ref.watch(lyricShiftsProvider),
    gaps: config.gaps,
  );
});
