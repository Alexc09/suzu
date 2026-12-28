import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart' as core;
import 'analysis/analysis_running.dart';
import 'clock.dart';
import 'chords/known_progressions.dart';
import 'config/tuning.dart';
import 'database/app_database.dart';
import 'database/connection.dart';
import 'repositories/favourites_repository.dart';
import 'repositories/labels_repository.dart';
import 'repositories/library_repository.dart';
import 'repositories/memories_repository.dart';
import 'repositories/play_history_repository.dart';
import 'repositories/playlist_repository.dart';
import 'repositories/smart_playlist_repository.dart';
import 'repositories/song_facts_repository.dart';
import 'repositories/sound_repository.dart';

/// The app database. Tests override it with an in-memory one
/// (`test/data/test_kit.dart`).
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = openAppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// "Now" for the data layer, as a function. It reads the app's one clock
/// (`lib/core/clock.dart`), so overriding that one moves both. Tests may also
/// override this one alone with a fixed time.
final clockProvider =
    Provider<Clock>((ref) => ref.watch(core.clockProvider).now);

/// Tuning numbers. The app overrides this before the first frame with
/// tuning.json as `main` loaded it (`appOverrides` in
/// lib/app/app_overrides.dart). The built-in defaults apply only where nothing
/// overrides it, as in most tests.
final tuningProvider = Provider<Tuning>((ref) => const Tuning());

/// The chord progressions with a name, read once at start from
/// `assets/config/chord_progressions.json`. Without them only numbers show.
final knownProgressionsProvider =
    Provider<List<KnownProgression>>((ref) => const []);

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) =>
    LibraryRepository(
      ref.watch(databaseProvider),
      ref.watch(clockProvider),
      openedFileSong: ref.watch(openedFileSongProvider),
      tuning: ref.watch(tuningProvider).library,
      songFilesChanged: (mediaStoreIds, {required isSoundSame}) => ref
          .read(analysisControlsProvider)
          .songFilesChanged(mediaStoreIds, isSoundSame: isSoundSame),
    ));

/// The song row of a file that another app opened with this one, which is not in the database. The
/// app fills it (lib/app/wiring/opened_files.dart); without it there are none.
final openedFileSongProvider =
    Provider<Future<Song?> Function(int songId)>((ref) => (_) async => null);

final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) =>
    PlaylistRepository(ref.watch(databaseProvider), ref.watch(clockProvider)));

final playHistoryRepositoryProvider = Provider<PlayHistoryRepository>((ref) =>
    PlayHistoryRepository(ref.watch(databaseProvider), ref.watch(clockProvider),
        ref.watch(tuningProvider).plays));

/// What Memories (Your stats) reads from the plays.
final memoriesRepositoryProvider = Provider<MemoriesRepository>((ref) =>
    MemoriesRepository(ref.watch(databaseProvider), ref.watch(clockProvider),
        ref.watch(tuningProvider).plays));

final favouritesRepositoryProvider = Provider<FavouritesRepository>((ref) =>
    FavouritesRepository(
        ref.watch(databaseProvider), ref.watch(clockProvider)));

final labelsRepositoryProvider = Provider<LabelsRepository>((ref) =>
    LabelsRepository(ref.watch(databaseProvider), ref.watch(clockProvider),
        ref.watch(tuningProvider).labels));

/// Tags after the user's fixes, per song (Filter, Search chips, similar
/// songs).
final songFactsRepositoryProvider = Provider<SongFactsRepository>((ref) {
  final tuning = ref.watch(tuningProvider);
  return SongFactsRepository(
      ref.watch(databaseProvider), tuning.labels, tuning.songTags, tuning.longMixes);
});

/// Keeps the embedding matrix and mixes cached for the app's lifetime; call
/// `invalidate()` on it after a scan or import.
final soundRepositoryProvider = Provider<SoundRepository>((ref) =>
    SoundRepository(ref.watch(databaseProvider), ref.watch(clockProvider),
        ref.watch(tuningProvider)));

/// Smart playlists: saving them and loading what their rules look at
/// (`lib/data/smart_playlist_providers.dart` has the live song lists).
final smartPlaylistRepositoryProvider = Provider<SmartPlaylistRepository>((ref) =>
    SmartPlaylistRepository(
        ref.watch(databaseProvider),
        ref.watch(clockProvider),
        ref.watch(songFactsRepositoryProvider),
        ref.watch(tuningProvider).plays));
