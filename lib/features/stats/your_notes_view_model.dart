import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart' show Song;
import '../../data/providers.dart';
import '../../platform/models/opened_file.dart';
import '../../platform/now_playing_song.dart';

/// The library's song that plays or is paused. Null when there is none, and for a file that another
/// app opened, which can have no note.
final playingLibrarySongProvider = FutureProvider.autoDispose<Song?>((ref) async {
  final songId = ref.watch(nowPlayingSongProvider.select((playing) => playing.value?.songId));
  if (songId == null || isOpenedFile(songId)) return null;
  return (await ref.watch(libraryRepositoryProvider).songsByIds([songId])).firstOrNull;
});
