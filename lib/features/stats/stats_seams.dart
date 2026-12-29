import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/shuffle/list_source.dart';

/// Plays [songIds] from [startIndex] as a list named [listName] of kind [source]. Features never
/// import each other, so the app fills this in with the player bar's controller.
typedef StatsPlaySongs =
    void Function(List<int> songIds, {required String listName, int startIndex, ListSource source});

void _ignorePlay(
  List<int> songIds, {
  required String listName,
  int startIndex = 0,
  ListSource source = ListSource.other,
}) {
  // No player wired in (tests, previews): playing does nothing.
}

/// Plays one song and goes on through the whole library.
final statsPlayFromLibraryProvider = Provider<void Function(int songId)>((ref) => (_) {});

final statsPlaySongsProvider = Provider<StatsPlaySongs>((ref) => _ignorePlay);
