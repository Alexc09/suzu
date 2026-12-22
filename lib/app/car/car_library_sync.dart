import 'dart:async';
import 'dart:isolate';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/providers.dart';
import '../../data/smart_playlist_providers.dart';
import '../../features/mixes/mix_wording.dart';
import '../../features/mixes/mixes_view_model.dart';
import '../../features/settings/app_languages.dart';
import '../../features/settings/app_settings_view_model.dart';
import '../../platform/car_service.dart';
import '../../platform/providers.dart';
import 'car_library_snapshot.dart';

/// Keeps the car's browse tree up to date: after a change it waits `car.snapshotDelayMs` for
/// more changes, then builds one snapshot and sends it to the playback service, only when it
/// differs from the last one sent. The car reads the saved snapshot, so it works while Flutter
/// is not running (docs/architecture.md › Android Auto).
class CarLibrarySync {
  CarLibrarySync(this._readInputs, this._car, this._delay, {this.onError = reportCarSyncError});

  /// Where a failed send is reported; the next change sends again.
  final void Function(Object error, StackTrace stack) onError;
  final Future<CarSnapshotInputs> Function() _readInputs;
  final CarService _car;
  final Duration _delay;
  Timer? _timer;
  Future<void>? _sending;
  bool _isChangedWhileSending = false;
  String? _lastSent;
  bool _isDisposed = false;

  /// Something the car shows changed; sends a new snapshot after the delay.
  void markChanged() {
    if (_isDisposed) return;
    _timer?.cancel();
    _timer = Timer(_delay, () => unawaited(sendNow().catchError(onError)));
  }

  /// Builds and sends the snapshot now. A change during a send sends once more after it.
  Future<void> sendNow() {
    final sending = _sending;
    if (sending != null) {
      _isChangedWhileSending = true;
      return sending;
    }
    return _sending = _sendUntilQuiet().whenComplete(() => _sending = null);
  }

  Future<void> _sendUntilQuiet() async {
    do {
      _isChangedWhileSending = false;
      final inputs = await _readInputs();
      // Thousands of songs take longer than a frame to encode.
      final json = await Isolate.run(() => buildCarSnapshotJson(inputs));
      if (_isDisposed) return;
      if (json != _lastSent) {
        await _car.setCarLibrary(json);
        _lastSent = json;
      }
    } while (_isChangedWhileSending && !_isDisposed);
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
  }
}

/// Reads everything the car shows, in a few grouped queries.
Future<CarSnapshotInputs> readCarSnapshotInputs(Ref ref) async {
  final tuning = ref.read(tuningProvider);
  final isAiOn = ref.read(aiEnabledProvider);
  final songs = await ref.read(libraryRepositoryProvider).watchLibrarySongs().first;
  final playlists = ref.read(playlistRepositoryProvider);
  final summaries = await playlists.watchPlaylists().first;
  final entries = await playlists.allEntriesWithPlaylistNames();
  final entriesByPlaylist = <int, List<({int position, int songId})>>{};
  for (final entry in entries) {
    (entriesByPlaylist[entry.playlistId] ??= []).add((
      position: entry.position,
      songId: entry.songId,
    ));
  }
  final mixes = isAiOn ? await _mixes(ref) : const <CarMixInput>[];
  final smartPlaylists = isAiOn ? await _smartPlaylists(ref) : const <CarPlaylistInput>[];
  return CarSnapshotInputs(
    songs: songs,
    recentSongIds: await ref
        .read(playHistoryRepositoryProvider)
        .recentlyPlayedSongIds(tuning.car.recentSongCount),
    favouriteSongIds: await ref.read(favouritesRepositoryProvider).watchFavouriteSongIds().first,
    playlists: [
      for (final summary in summaries)
        CarPlaylistInput(
          id: summary.playlist.id,
          name: summary.playlist.name,
          songIds: [
            for (final entry
                in (entriesByPlaylist[summary.playlist.id] ?? [])
                  ..sort((a, b) => a.position.compareTo(b.position)))
              entry.songId,
          ],
        ),
    ],
    smartPlaylists: smartPlaylists,
    mixes: mixes,
    isAiOn: isAiOn,
    playRule: tuning.plays,
    recentLimit: tuning.car.recentSongCount,
    songFiles: await ref.read(databaseProvider).songQueries.presentSongFiles(),
  );
}

/// The mixes in the app's order (Home's first) with the app's own titles.
Future<List<CarMixInput>> _mixes(Ref ref) async {
  final state = await readMixesOnce(ref);
  final l10n = _appLocalizations(ref);
  return [
    for (final mix in state.all)
      CarMixInput(
        mixIndex: mix.mixIndex,
        name: mix.moodName(l10n),
        title: mix.fullTitle(l10n),
        songIds: mix.songIds,
      ),
  ];
}

/// The smart playlists in creation order, with the songs their rules match now. The car keeps this list
/// while the app is closed, so one that lacks chord progressions goes without songs: the car then keeps
/// its last list of it. A change follows once they are worked out.
Future<List<CarPlaylistInput>> _smartPlaylists(Ref ref) async => [
  for (final smart in await readSmartPlaylistsNow(ref))
    CarPlaylistInput(
      id: smart.playlist.id,
      name: smart.playlist.name,
      songIds: smart.lacksProgressions ? null : smart.songIds,
    ),
];

/// The app's language (Settings › Look › App language, or the phone's).
AppLocalizations _appLocalizations(Ref ref) {
  final picked = pickedAppLanguage(ref.read(appSettingsProvider).appLanguage);
  return lookupAppLocalizations(picked ?? phoneAppLanguage(PlatformDispatcher.instance.locales));
}

/// Starts the car sync for the life of the main shell. Read once by the main shell.
final carLibrarySyncProvider = Provider<CarLibrarySync>((ref) {
  final sync = CarLibrarySync(
    () => readCarSnapshotInputs(ref),
    ref.watch(carServiceProvider),
    Duration(milliseconds: ref.read(tuningProvider).car.snapshotDelayMs),
  );
  void changed() => sync.markChanged();
  final subscriptions = [
    ref.read(libraryRepositoryProvider).watchLibrarySongs().listen((_) => changed()),
    ref.read(favouritesRepositoryProvider).watchFavouriteSongIds().listen((_) => changed()),
    ref.read(playlistRepositoryProvider).watchPlaylists().listen((_) => changed()),
    ref
        .read(playHistoryRepositoryProvider)
        .watchRecentlyPlayedSongIds(ref.read(tuningProvider).car.recentSongCount)
        .listen((_) => changed()),
  ];
  // A smart playlist's songs change with its rules, tags, fixes, ratings and plays. Followed
  // only while the AI features are on: the car shows no smart playlists otherwise, and a
  // listener would keep working out every playlist's songs in the background.
  // Listened to through the container: nobody listens to this provider itself, so a listener of its own
  // is paused and would miss the progressions worked out meanwhile.
  ProviderSubscription<AsyncValue<List<SmartPlaylistSongs>>>? smartPlaylistsFollow;
  void followSmartPlaylists({required bool isAiOn}) {
    smartPlaylistsFollow?.close();
    smartPlaylistsFollow = isAiOn
        ? ref.container.listen(smartPlaylistSongsProvider, (_, _) => changed())
        : null;
  }

  followSmartPlaylists(isAiOn: ref.read(aiEnabledProvider));
  ref.listen(aiEnabledProvider, (_, isAiOn) {
    followSmartPlaylists(isAiOn: isAiOn);
    changed();
  });
  ref.listen(analysisResultsRevisionProvider, (_, _) => changed());
  ref.listen(appSettingsProvider.select((settings) => settings.appLanguage), (_, _) => changed());
  ref.onDispose(() {
    smartPlaylistsFollow?.close();
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    sync.dispose();
  });
  return sync;
});

/// Reports a failed send; the next change sends again.
void reportCarSyncError(Object error, StackTrace stack) => FlutterError.reportError(
  FlutterErrorDetails(
    exception: error,
    stack: stack,
    library: 'car library sync',
    context: ErrorDescription('while sending the Android Auto browse tree'),
  ),
);
