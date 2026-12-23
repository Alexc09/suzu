import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../selection/selectable_song_list.dart';

/// "Delete from phone" (design tonal-select.js): moves the songs' files to Android's trash,
/// with a question first unless Delete without asking is on, and shows the Undo. [place] is the list the delete came from, so a single
/// song's Undo can sit where its row was; null when it came from outside a list (Now playing,
/// the queue).
typedef DeleteSongs =
    Future<void> Function(BuildContext context, List<int> songIds, {SongListPlace? place});

/// Features can't import `lib/app`, so the app fills this in (`lib/app/wiring/feature_actions.dart`).
/// The default does nothing, so features work alone in tests.
final deleteSongsProvider = Provider<DeleteSongs>((ref) => _ignoreDelete);

Future<void> _ignoreDelete(BuildContext context, List<int> songIds, {SongListPlace? place}) async {
  // No delete wired in (tests, previews).
}
