import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/shuffle/shuffle_choice.dart';
import 'models.dart';
import 'player_service.dart';
import 'providers.dart';

export 'models.dart' show ExtrasColourList, LikeTapped, NowPlayingExtrasTap, ShuffleTapped;

/// What Android's own surfaces need from the app, and their taps on Like and Shuffle. The
/// Kotlin side is extras/NowPlayingExtras.kt.
abstract interface class NowPlayingExtrasService {
  /// Taps on Like and Shuffle, while the app runs.
  Stream<NowPlayingExtrasTap> get taps;

  /// The song playing now ([songId] null with nothing playing), its heart, the
  /// shuffle that is on, and the one a tap on Shuffle turns on.
  Future<void> setState({
    required int? songId,
    required bool isFavourite,
    required ShuffleKind shuffle,
    required ShuffleKind shuffleAfterTap,
  });

  /// The app's light and dark widget colours and its theme setting ('SYSTEM', 'LIGHT', 'DARK').
  Future<void> setColours({
    required ExtrasColourList light,
    required ExtrasColourList dark,
    required String themeMode,
  });
}

/// [NowPlayingExtrasService] over the player's Pigeon bridge (Kotlin extras/NowPlayingExtras.kt).
class PlayerBackedNowPlayingExtrasService implements NowPlayingExtrasService {
  PlayerBackedNowPlayingExtrasService(this._player);

  final PlayerService _player;

  @override
  Stream<NowPlayingExtrasTap> get taps => _player.extrasTaps;

  @override
  Future<void> setState({
    required int? songId,
    required bool isFavourite,
    required ShuffleKind shuffle,
    required ShuffleKind shuffleAfterTap,
  }) => _player.setNowPlayingExtras(
    songId: songId,
    isFavourite: isFavourite,
    shuffle: shuffle,
    shuffleAfterTap: shuffleAfterTap,
  );

  @override
  Future<void> setColours({
    required ExtrasColourList light,
    required ExtrasColourList dark,
    required String themeMode,
  }) => _player.setWidgetColours(light: light, dark: dark, themeMode: themeMode);
}

final nowPlayingExtrasServiceProvider = Provider<NowPlayingExtrasService>(
  (ref) => PlayerBackedNowPlayingExtrasService(ref.watch(playerServiceProvider)),
);
