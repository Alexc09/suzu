import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What fills the middle of Now playing.
enum NowPlayingMode {
  cover,
  lyrics,
  chords;

  /// What the button of [mode] leads to: there, or back to the cover.
  NowPlayingMode toggled(NowPlayingMode mode) => this == mode ? cover : mode;
}

/// Counts the times something outside Now playing asked for the chords while it was open (a tap on
/// the notification "Analysing chords"); the open page then shows them.
class ChordsAsked extends Notifier<int> {
  @override
  int build() => 0;

  void ask() => state++;
}

final chordsAskedProvider = NotifierProvider<ChordsAsked, int>(ChordsAsked.new);
