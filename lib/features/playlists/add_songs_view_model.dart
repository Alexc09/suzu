import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/logic/text_fold.dart';
import '../../data/providers.dart';
import '../../data/queries/library_song.dart';
import 'smart/smart_playlist_data.dart';

/// How many songs the sheet lists at once; typing finds the rest (design `PICK_MAX`).
const int addSongsShownCount = 100;

@immutable
class AddSongsState {
  const AddSongsState({
    this.isLoading = true,
    this.songIdsInPlaylist = const {},
    this.entryCount = 0,
    this.pickedIds = const [],
    this.query = '',
    this.shown = const [],
    this.matchCount = 0,
  });

  final bool isLoading;

  /// Songs the playlist holds already: shown ticked, and not added twice.
  final Set<int> songIdsInPlaylist;
  final int entryCount;

  /// In the order they were ticked, which is the order they are added in.
  final List<int> pickedIds;
  final String query;

  /// The first [addSongsShownCount] songs [query] finds.
  final List<LibrarySong> shown;
  final int matchCount;

  AddSongsState copyWith({
    List<int>? pickedIds,
    String? query,
    List<LibrarySong>? shown,
    int? matchCount,
  }) => AddSongsState(
    isLoading: false,
    songIdsInPlaylist: songIdsInPlaylist,
    entryCount: entryCount,
    pickedIds: pickedIds ?? this.pickedIds,
    query: query ?? this.query,
    shown: shown ?? this.shown,
    matchCount: matchCount ?? this.matchCount,
  );
}

/// Add songs (a playlist's menu): the library with a search box, and the songs ticked in it.
class AddSongsViewModel extends Notifier<AddSongsState> {
  AddSongsViewModel(this.playlistId);

  final int playlistId;
  List<(LibrarySong, String)> _songsWithText = const [];

  @override
  AddSongsState build() {
    // Only kept alive: a rescan while the sheet is open must not drop the ticks.
    ref.listen(presentSongsByIdProvider, (_, _) {});
    _load();
    return const AddSongsState();
  }

  Future<void> _load() async {
    final songs = (await ref.read(presentSongsByIdProvider.future)).values.toList();
    final entries = await ref.read(playlistRepositoryProvider).presentSongIds(playlistId);
    if (!ref.mounted) return;
    _songsWithText = [
      for (final song in songs.sortedByCompare(
        (s) => foldForSearch(s.title),
        compareAsciiLowerCase,
      ))
        (song, foldForSearch('${song.title} ${song.artist} ${song.album}')),
    ];
    state = AddSongsState(
      isLoading: false,
      songIdsInPlaylist: entries.toSet(),
      entryCount: entries.length,
    );
    search('');
  }

  void search(String query) {
    final wanted = foldForSearch(query.trim());
    final matches = [
      for (final (song, text) in _songsWithText)
        if (text.contains(wanted)) song,
    ];
    state = state.copyWith(
      query: query.trim(),
      shown: matches.take(addSongsShownCount).toList(),
      matchCount: matches.length,
    );
  }

  void toggle(int songId) => state = state.copyWith(
    pickedIds: state.pickedIds.contains(songId)
        ? [
            for (final id in state.pickedIds)
              if (id != songId) id,
          ]
        : [...state.pickedIds, songId],
  );
}

final addSongsViewModelProvider = NotifierProvider.autoDispose
    .family<AddSongsViewModel, AddSongsState, int>(AddSongsViewModel.new);
