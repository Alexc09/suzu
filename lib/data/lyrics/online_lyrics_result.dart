import 'package:flutter/foundation.dart';

import 'lyrics_models.dart';

/// What "Find lyrics online" ended with. The lyrics view shows one state per kind (design:
/// found, found without timing, LRCLIB has none, no internet, couldn't reach LRCLIB, and
/// online lyrics turned off).
@immutable
sealed class OnlineLyricsResult {
  const OnlineLyricsResult();
}

/// LRCLIB had lyrics: [lyrics] is [SyncedLyrics] when it had timings, else [PlainLyrics].
final class OnlineLyricsFound extends OnlineLyricsResult {
  const OnlineLyricsFound(this.lyrics);
  final SongLyrics lyrics;

  bool get isSynced => lyrics.isSynced;

  @override
  bool operator ==(Object other) => other is OnlineLyricsFound && other.lyrics == lyrics;

  @override
  int get hashCode => lyrics.hashCode;

  @override
  String toString() => 'OnlineLyricsFound($lyrics)';
}

/// LRCLIB has no lyrics for the song. [isInstrumental]: LRCLIB marks it as having no singing.
/// Also the answer for a "not found" remembered from an earlier lookup.
final class OnlineLyricsNotFound extends OnlineLyricsResult {
  const OnlineLyricsNotFound({this.isInstrumental = false});
  final bool isInstrumental;

  @override
  bool operator ==(Object other) =>
      other is OnlineLyricsNotFound && other.isInstrumental == isInstrumental;

  @override
  int get hashCode => isInstrumental.hashCode;

  @override
  String toString() => 'OnlineLyricsNotFound(isInstrumental: $isInstrumental)';
}

/// The phone is offline.
final class OnlineLyricsNoInternet extends OnlineLyricsResult {
  const OnlineLyricsNoInternet();

  @override
  bool operator ==(Object other) => other is OnlineLyricsNoInternet;

  @override
  int get hashCode => (OnlineLyricsNoInternet).hashCode;
}

/// Online, but LRCLIB did not answer usefully: timeout, server error, a broken answer, or it
/// asked us to wait (rate limit). [reason] is for logs, not for the screen.
final class OnlineLyricsUnreachable extends OnlineLyricsResult {
  const OnlineLyricsUnreachable(this.reason);
  final String reason;

  @override
  bool operator ==(Object other) => other is OnlineLyricsUnreachable && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'OnlineLyricsUnreachable($reason)';
}

/// The user has online lyrics lookups turned off, or turned them off while one ran.
final class OnlineLyricsTurnedOff extends OnlineLyricsResult {
  const OnlineLyricsTurnedOff();

  @override
  bool operator ==(Object other) => other is OnlineLyricsTurnedOff;

  @override
  int get hashCode => (OnlineLyricsTurnedOff).hashCode;
}
