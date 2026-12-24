import 'dart:async';

import '../core/shuffle/shuffle_choice.dart';
import 'now_playing_extras_service.dart';

typedef SentExtrasState = ({
  int? songId,
  bool isFavourite,
  ShuffleKind shuffle,
  ShuffleKind shuffleAfterTap,
});

typedef SentWidgetColours = ({
  ExtrasColourList light,
  ExtrasColourList dark,
  String themeMode,
  int? songId,
  WidgetSongStyle songStyle,
  ExtrasColourList ownLight,
  ExtrasColourList ownDark,
});

/// In-memory [NowPlayingExtrasService] for tests: records what the app sent, and [tap] stands in
/// for a tap on the notification or a widget.
class FakeNowPlayingExtrasService implements NowPlayingExtrasService {
  final _taps = StreamController<NowPlayingExtrasTap>.broadcast(sync: true);

  /// Every state sent, oldest first.
  final List<SentExtrasState> sentStates = [];

  /// Every colour set sent, oldest first.
  final List<SentWidgetColours> sentColours = [];

  void tap(NowPlayingExtrasTap tap) => _taps.add(tap);

  @override
  Stream<NowPlayingExtrasTap> get taps => _taps.stream;

  @override
  Future<void> setState({
    required int? songId,
    required bool isFavourite,
    required ShuffleKind shuffle,
    required ShuffleKind shuffleAfterTap,
  }) async => sentStates.add((
    songId: songId,
    isFavourite: isFavourite,
    shuffle: shuffle,
    shuffleAfterTap: shuffleAfterTap,
  ));

  @override
  Future<void> setColours({
    required ExtrasColourList light,
    required ExtrasColourList dark,
    required String themeMode,
    required int? songId,
    required WidgetSongStyle songStyle,
    required ExtrasColourList ownLight,
    required ExtrasColourList ownDark,
  }) async => sentColours.add((
    light: light,
    dark: dark,
    themeMode: themeMode,
    songId: songId,
    songStyle: songStyle,
    ownLight: ownLight,
    ownDark: ownDark,
  ));
}
