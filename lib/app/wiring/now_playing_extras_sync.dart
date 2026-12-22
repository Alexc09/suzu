import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/theme/app_theme.dart';
import '../../data/providers.dart';
import '../../features/now_playing/now_playing_view_model.dart';
import '../../features/player_bar/player_bar.dart';
import '../../platform/models.dart';
import '../../platform/now_playing_extras_service.dart';
import '../../platform/providers.dart';
import '../theme_settings.dart';
import 'cover_hue_sync.dart';
import 'shuffle_wiring.dart';

/// Keeps Like and Shuffle on the media notification, the lock screen and the home-screen
/// widgets in step with the app (design tonal-android-extras.html), and carries out their taps
/// by the app's own rules: the heart as in Now playing ([NowPlayingActions]), and Shuffle goes on
/// to the next kind ([ShuffleFlow.onNotificationTap]). Also sends the app's colours for the
/// widgets.
class NowPlayingExtrasSync {
  NowPlayingExtrasSync(this._ref, this._service);

  final Ref _ref;
  final NowPlayingExtrasService _service;
  Set<int> _favourites = const {};
  ({int? songId, bool isFavourite, ShuffleKind shuffle, ShuffleKind shuffleAfterTap})? _lastSent;

  /// Each tap waits for the one before: two quick taps are two steps.
  Future<void> _shuffleTaps = Future.value();
  bool _isDisposed = false;

  Future<void> onTap(NowPlayingExtrasTap tap) async {
    switch (tap) {
      case LikeTapped(:final songId) when isOpenedFile(songId):
        break; // A file opened from another app can't be a Favourite.
      case LikeTapped(:final songId):
        await _ref.read(nowPlayingActionsProvider).toggleFavourite(songId);
      case ShuffleTapped():
        final previous = _shuffleTaps;
        final done = Completer<void>();
        _shuffleTaps = done.future;
        await previous;
        try {
          if (!_isDisposed) await _ref.read(shuffleFlowProvider).onNotificationTap();
        } finally {
          done.complete();
        }
    }
  }

  void onFavourites(List<int> songIds) {
    _favourites = songIds.toSet();
    unawaited(sendState());
  }

  void dispose() => _isDisposed = true;

  /// Sends the song playing now, its heart and the shuffle state, when they changed.
  Future<void> sendState() async {
    final shuffle = _ref.read(playerControllerProvider).shuffleKind;
    final shuffleAfterTap = await _ref.read(shuffleFlowProvider).kindAfterTap();
    // Changed meanwhile: that change sends its own state, and these two would not fit together.
    if (_isDisposed || _ref.read(playerControllerProvider).shuffleKind != shuffle) return;
    final songId = _ref.read(playerServiceProvider).state.currentSongId;
    final state = (
      songId: songId,
      isFavourite: songId != null && _favourites.contains(songId),
      shuffle: shuffle,
      shuffleAfterTap: shuffleAfterTap,
    );
    if (state == _lastSent) return;
    _lastSent = state;
    await _service.setState(
      songId: state.songId,
      isFavourite: state.isFavourite,
      shuffle: state.shuffle,
      shuffleAfterTap: state.shuffleAfterTap,
    );
  }

  /// The widget colours from the app's theme, light and dark, as the app itself builds them. Not
  /// before the playing song's colour is known: Kotlin kept the right ones from the last time.
  void sendColours(ThemeSettings settings) {
    if (settings.isCoverHuePending) return;
    ExtrasColourList colours(Brightness brightness) {
      final scheme = buildAppTheme(
        settings.theme,
        brightness,
        coverHue: settings.coverHue,
      ).colorScheme;
      return [
        for (final color in [
          scheme.surfaceContainer,
          scheme.onSurface,
          scheme.onSurfaceVariant,
          scheme.primary,
          scheme.onPrimary,
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
          scheme.surfaceContainerHigh,
        ])
          color.toARGB32(),
      ];
    }

    unawaited(
      _service.setColours(
        light: colours(Brightness.light),
        dark: colours(Brightness.dark),
        themeMode: switch (settings.theme.themeMode) {
          ThemeMode.system => 'SYSTEM',
          ThemeMode.light => 'LIGHT',
          ThemeMode.dark => 'DARK',
        },
      ),
    );
  }
}

/// Starts the sync for the life of the main shell. Read once by the main shell.
final nowPlayingExtrasSyncProvider = Provider<NowPlayingExtrasSync>((ref) {
  final service = ref.watch(nowPlayingExtrasServiceProvider);
  final sync = NowPlayingExtrasSync(ref, service);
  final subscriptions = [
    service.taps.listen((tap) => unawaited(sync.onTap(tap))),
    ref.read(favouritesRepositoryProvider).watchFavouriteSongIds().listen(sync.onFavourites),
    ref
        .read(playerServiceProvider)
        .states
        .map((state) => state.currentSongId)
        .distinct()
        .listen((_) => unawaited(sync.sendState())),
  ];
  ref.listen(
    playerControllerProvider.select((session) => (session.shuffleKind, session.listSongIds)),
    (_, _) => unawaited(sync.sendState()),
  );
  ref.listen(aiEnabledProvider, (_, _) => unawaited(sync.sendState()));
  // It finds out the song's colour, which the widget colours wait for.
  ref.read(coverHueSyncProvider);
  ref.listen(
    themeSettingsProvider,
    (_, settings) => sync.sendColours(settings),
    fireImmediately: true,
  );
  unawaited(sync.sendState());
  ref.onDispose(() {
    sync.dispose();
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
  });
  return sync;
});
