import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Plays [songIds] from [startIndex] as a list named [listName]. Features never import each
/// other, so the app fills this in with the player bar's controller (CODING_STANDARDS §1).
typedef StatsPlaySongs =
    void Function(
      List<int> songIds, {
      required String listName,
      int startIndex,
    });

void _ignorePlay(
  List<int> songIds, {
  required String listName,
  int startIndex = 0,
}) {
  // No player wired in (tests, previews): playing does nothing.
}

final statsPlaySongsProvider = Provider<StatsPlaySongs>((ref) => _ignorePlay);
