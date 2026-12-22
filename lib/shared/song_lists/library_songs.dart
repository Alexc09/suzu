import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/queries/library_song.dart';

/// Every present song with the list-row columns, live. One read of the library per change, shared by
/// the Library's tabs and pages and by the style pages.
final librarySongsProvider = StreamProvider<List<LibrarySong>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchLibrarySongs(),
);

/// Present songs by id, for pages that know their songs by id: albums, artists, folders, styles.
final librarySongsByIdProvider = Provider<AsyncValue<Map<int, LibrarySong>>>(
  (ref) => ref.watch(librarySongsProvider).whenData((songs) => {for (final s in songs) s.id: s}),
);
