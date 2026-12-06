import 'dart:async';

import 'now_playing_extras_service.dart';

/// In-memory [NowPlayingExtrasService] for tests: records what the app sent, and [tap] stands in
/// for a tap on the notification or a widget.
class FakeNowPlayingExtrasService implements NowPlayingExtrasService {
  final _taps = StreamController<NowPlayingExtrasTap>.broadcast(sync: true);

  /// Every state sent, oldest first.
  final List<({int? songId, bool isFavourite, bool isShuffleOn})> sentStates = [];

  /// Every colour set sent, oldest first.
  final List<({ExtrasColourList light, ExtrasColourList dark, String themeMode})> sentColours = [];

  void tap(NowPlayingExtrasTap tap) => _taps.add(tap);

  @override
  Stream<NowPlayingExtrasTap> get taps => _taps.stream;

  @override
  Future<void> setState({required int? songId, required bool isFavourite, required bool isShuffleOn}) async =>
      sentStates.add((songId: songId, isFavourite: isFavourite, isShuffleOn: isShuffleOn));

  @override
  Future<void> setColours({
    required ExtrasColourList light,
    required ExtrasColourList dark,
    required String themeMode,
  }) async => sentColours.add((light: light, dark: dark, themeMode: themeMode));
}
