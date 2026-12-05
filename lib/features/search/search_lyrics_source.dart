import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'search_engine.dart';

/// Where Search gets lyric lines from.
abstract interface class SearchLyricsSource {
  /// Every line of every song with lyrics on the phone, sent again whenever they change. Each
  /// call gives a new stream (a search screen listens once per build).
  Stream<List<SearchLyricLine>> watchLines();
}

/// No lyrics yet: the lyrics feature is not wired in.
class NoSearchLyrics implements SearchLyricsSource {
  const NoSearchLyrics();

  @override
  Stream<List<SearchLyricLine>> watchLines() => Stream.value(const []);
}

/// The lyric lines Search looks through. Empty until the lyrics feature exists; the app fills
/// it in at start by overriding this provider (features never import each other).
final searchLyricsSourceProvider = Provider<SearchLyricsSource>(
  (ref) => const NoSearchLyrics(),
);
