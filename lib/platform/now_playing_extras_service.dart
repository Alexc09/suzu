import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A tap on Like or Shuffle in a part Android draws: the media notification, the lock screen or
/// a home-screen widget (design tonal-android-extras.html).
sealed class NowPlayingExtrasTap {
  const NowPlayingExtrasTap();
}

/// The heart: add [songId] to Favourites, or take it out.
final class LikeTapped extends NowPlayingExtrasTap {
  const LikeTapped(this.songId);

  final int songId;

  @override
  bool operator ==(Object other) => other is LikeTapped && other.songId == songId;

  @override
  int get hashCode => songId.hashCode;
}

/// Shuffle on or off for the songs playing now.
final class ShuffleTapped extends NowPlayingExtrasTap {
  const ShuffleTapped();

  @override
  bool operator ==(Object other) => other is ShuffleTapped;

  @override
  int get hashCode => 0;
}

/// The widget colours: [surfaceContainer, onSurface, onSurfaceVariant, primary, onPrimary,
/// secondaryContainer, onSecondaryContainer, surfaceContainerHigh] as ARGB ints.
typedef ExtrasColourList = List<int>;

/// What Android's own surfaces need from the app, and their taps on Like and Shuffle. The
/// Kotlin side is extras/NowPlayingExtras.kt.
abstract interface class NowPlayingExtrasService {
  /// Taps on Like and Shuffle, while the app runs.
  Stream<NowPlayingExtrasTap> get taps;

  /// The song playing now ([songId] null with nothing playing), its heart and the shuffle state.
  Future<void> setState({required int? songId, required bool isFavourite, required bool isShuffleOn});

  /// The app's light and dark widget colours and its theme setting ('SYSTEM', 'LIGHT', 'DARK').
  Future<void> setColours({
    required ExtrasColourList light,
    required ExtrasColourList dark,
    required String themeMode,
  });
}

/// TEMPORARY MethodChannel version (Kotlin extras/NowPlayingExtrasChannel.kt), until the Pigeon
/// bridge gets these calls.
class MethodChannelNowPlayingExtrasService implements NowPlayingExtrasService {
  MethodChannelNowPlayingExtrasService() {
    _channel.setMethodCallHandler(_onCall);
  }

  static const _channel = MethodChannel('dev.musicplayer.music_player/now_playing_extras');

  final _taps = StreamController<NowPlayingExtrasTap>.broadcast();

  @override
  Stream<NowPlayingExtrasTap> get taps => _taps.stream;

  Future<void> _onCall(MethodCall call) async {
    switch (call.method) {
      case 'likeTapped':
        final arguments = call.arguments as Map<Object?, Object?>;
        _taps.add(LikeTapped(arguments['songId']! as int));
      case 'shuffleTapped':
        _taps.add(const ShuffleTapped());
      default:
        throw MissingPluginException('No handler for ${call.method}');
    }
  }

  @override
  Future<void> setState({required int? songId, required bool isFavourite, required bool isShuffleOn}) =>
      _send('setState', {
        'songId': songId,
        'isFavourite': isFavourite,
        'isShuffleOn': isShuffleOn,
      });

  @override
  Future<void> setColours({
    required ExtrasColourList light,
    required ExtrasColourList dark,
    required String themeMode,
  }) => _send('setColours', {
    'light': light,
    'dark': dark,
    'themeMode': themeMode,
  });

  /// No Kotlin side (widget tests, or a platform without one): nothing to keep in step.
  Future<void> _send(String method, Map<String, Object?> arguments) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      return;
    }
  }
}

final nowPlayingExtrasServiceProvider = Provider<NowPlayingExtrasService>(
  (ref) => MethodChannelNowPlayingExtrasService(),
);
