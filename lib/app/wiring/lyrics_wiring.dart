import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../core/shuffle/list_source.dart';
import '../../data/lyrics/lyrics_cache.dart';
import '../../data/lyrics/lyrics_providers.dart';
import '../../data/lyrics/lyrics_repository.dart';
import '../../features/now_playing/now_playing_page.dart';
import '../../features/player_bar/player_bar.dart';
import '../../features/search/search_engine.dart';
import '../../features/search/search_lyrics_source.dart';
import '../../features/settings/lyrics_section.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';

/// Search's lyric lines: every lyrics line saved from online lookups, sent again each time a
/// lookup saves new lyrics.
class RepositorySearchLyrics implements SearchLyricsSource {
  RepositorySearchLyrics(this._ref);

  final Ref _ref;

  @override
  Stream<List<SearchLyricLine>> watchLines() {
    StreamSubscription<void>? saves;
    late final StreamController<List<SearchLyricLine>> lines;
    Future<void> send(LyricsRepository repository) async {
      final stored = await repository.allStoredLines();
      if (!lines.isClosed) lines.add(_searchLines(stored));
    }

    lines = StreamController(
      onListen: () async {
        try {
          final repository = await _ref.read(lyricsRepositoryProvider.future);
          if (lines.isClosed) return;
          // Listen before the first read, so a save during it is not missed.
          saves = repository.savedChanges.listen((_) => send(repository));
          await send(repository);
        } on Object catch (error) {
          // Search still works without lyrics: it gets no lyric lines instead of loading
          // forever.
          debugPrint('Lyrics for Search could not load: $error');
          if (!lines.isClosed) lines.add(const []);
        }
      },
      onCancel: () async {
        await saves?.cancel();
        await lines.close();
      },
    );
    return lines.stream;
  }

  static List<SearchLyricLine> _searchLines(List<StoredLyricLine> lines) => [
    for (final line in lines)
      SearchLyricLine(
        songId: line.songId,
        text: line.text,
        startMs: line.startMs,
      ),
  ];
}

/// A Lyrics result in Search: plays the song from that line (from the start when the lyrics
/// have no times) and opens Now playing in lyrics mode. It plays from Search, as a Songs result.
Future<void> playFromLyricLine(
  Ref ref,
  int songId,
  int? startMs, {
  required String listName,
}) async {
  await ref
      .read(playerControllerProvider.notifier)
      .playSongs(
        [songId],
        listName: listName,
        startPositionMs: startMs ?? 0,
        source: ListSource.search,
      );
  final navigator = ref.read(rootNavigatorKeyProvider).currentState;
  await navigator?.push(NowPlayingPage.route(startsInLyrics: true));
}

/// Wires the lyrics data layer to the platform, and Search and Settings to the lyrics.
List<Override> lyricsOverrides() => [
  lyricsFilesServiceProvider.overrideWith(
    (ref) => ref.watch(songLyricsServiceProvider),
  ),
  settingsLyricsFilesProvider.overrideWith(
    (ref) => ref.watch(songLyricsServiceProvider),
  ),
  searchLyricsSourceProvider.overrideWith(RepositorySearchLyrics.new),
];
