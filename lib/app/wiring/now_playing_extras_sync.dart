import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/providers.dart';
import '../../features/now_playing/now_playing_view_model.dart';
import '../../features/player_bar/player_bar.dart';
import '../../platform/now_playing_extras_service.dart';
import '../../platform/providers.dart';
import '../theme_settings.dart';
import 'shuffle_wiring.dart';

/// Keeps Like and Shuffle on the media notification, the lock screen and the home-screen
/// widgets in step with the app (design tonal-android-extras.html), and carries out their taps
/// exactly as the app's own buttons do: the heart in Now playing ([NowPlayingActions]) and Now
/// playing's Shuffle button ([ShuffleFlow.toggleShuffle], the app's shuffle rules). Also sends the
/// app's colours for the widgets.
class NowPlayingExtrasSync {
  NowPlayingExtrasSync(this._ref, this._service);

  final Ref _ref;
  final NowPlayingExtrasService _service;
  Set<int> _favourites = const {};
  ({int? songId, bool isFavourite, bool isShuffleOn})? _lastSent;

  Future<void> onTap(NowPlayingExtrasTap tap) async {
    switch (tap) {
      case LikeTapped(:final songId):
        await _ref.read(nowPlayingActionsProvider).toggleFavourite(songId);
      case ShuffleTapped():
        await _ref.read(shuffleFlowProvider).toggleShuffle();
    }
  }

  void onFavourites(List<int> songIds) {
    _favourites = songIds.toSet();
    sendState();
  }

  /// Sends the song playing now, its heart and the shuffle state, when they changed.
  void sendState() {
    final songId = _ref.read(playerServiceProvider).state.currentSongId;
    final state = (
      songId: songId,
      isFavourite: songId != null && _favourites.contains(songId),
      isShuffleOn: _ref.read(playerControllerProvider).isShuffleOn,
    );
    if (state == _lastSent) return;
    _lastSent = state;
    unawaited(
      _service.setState(
        songId: state.songId,
        isFavourite: state.isFavourite,
        isShuffleOn: state.isShuffleOn,
      ),
    );
  }

  /// The widget colours from the app's theme, light and dark, as the app itself builds them.
  void sendColours(ThemeSettings settings) {
    ExtrasColourList colours(Brightness brightness) {
      final scheme = buildAppTheme(
        settings.colorTheme,
        brightness,
        tonalHue: settings.tonalHue,
        isAmoledBlack: brightness == Brightness.dark && settings.theme.isAmoledBlack,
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
        .listen((_) => sync.sendState()),
  ];
  ref.listen(
    playerControllerProvider.select((session) => session.isShuffleOn),
    (_, _) => sync.sendState(),
  );
  ref.listen(themeSettingsProvider, (_, settings) => sync.sendColours(settings), fireImmediately: true);
  sync.sendState();
  ref.onDispose(() {
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
  });
  return sync;
});
