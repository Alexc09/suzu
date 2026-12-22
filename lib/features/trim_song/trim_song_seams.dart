import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/trim_service.dart';

/// What the trim page asks the rest of the app to do around a save. Features never import each
/// other, so the app fills this in at start (lib/app/trim/); the default does nothing, so the page
/// works alone in tests.
class TrimSongSeams {
  const TrimSongSeams({this.releaseSong = _ignore, this.afterTrim = _ignoreAfter});

  /// Right before the file changes: the player lets go of the song if it is playing it. The function
  /// it returns puts the player back, for a file that stayed as it was.
  final Future<Future<void> Function()> Function(int songId) releaseSong;

  /// After a saved trim: the library row gets the new length, the song is queued for
  /// re-analysis, and the player reloads the song if it still holds it.
  final Future<void> Function(int songId, TrimOutcome outcome) afterTrim;
}

// No player wired in (tests, previews).
Future<Future<void> Function()> _ignore(int songId) async => () async {};

Future<void> _ignoreAfter(int songId, TrimOutcome outcome) async {
  // No library or player wired in (tests, previews).
}

final trimSongSeamsProvider = Provider<TrimSongSeams>((ref) => const TrimSongSeams());
