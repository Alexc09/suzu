import 'package:flutter/foundation.dart';

import '../../data/logic/sound_mixes.dart';
import '../../core/format/mix_reason.dart';

export '../../data/logic/sound_mixes.dart' show MixMood;
export '../../core/format/mix_reason.dart' show MixReasonKind, PartOfDay;

/// A song as Home's rows show it.
@immutable
class HomeSong {
  const HomeSong({
    required this.id,
    required this.mediaStoreId,
    required this.title,
    required this.artist,
  });

  final int id;
  final int mediaStoreId;
  final String title;
  final String artist;

  @override
  bool operator ==(Object other) =>
      other is HomeSong &&
      other.id == id &&
      other.mediaStoreId == mediaStoreId &&
      other.title == title &&
      other.artist == artist;

  @override
  int get hashCode => Object.hash(id, mediaStoreId, title, artist);
}

/// A song with its completed plays this month.
typedef HomePlayedSong = ({HomeSong song, int playCount});

/// Row 1, "More like what you played": songs that sound close to [seed].
@immutable
class HomeMoreLikeRow {
  const HomeMoreLikeRow({required this.seed, required this.songs});
  final HomeSong seed;
  final List<HomeSong> songs;
}

/// A sound mix row on Home.
@immutable
class HomeMixRow {
  const HomeMixRow({
    required this.mixIndex,
    required this.mood,
    required this.names,
    required this.songCount,
    required this.songs,
    this.styleWord,
  });

  final int mixIndex;
  final MixMood mood;

  /// A style shown after the mood when another mix has the same mood ("K-pop"), else null.
  final String? styleWord;

  /// Short names from the example songs.
  final List<String> names;
  final int songCount;

  /// The strip: examples first, then the most typical songs.
  final List<HomeSong> songs;
}

@immutable
class HomeState {
  const HomeState({
    required this.hasMusicAccess,
    required this.songCount,
    this.folderCount = 0,
    required this.analysedSongCount,
    required this.recentlyPlayed,
    required this.favourites,
    required this.favouriteCount,
    required this.mostPlayed,
    required this.hasHistory,
    this.moreLikeRow,
    this.mixRows = const [],
    this.mixCount = 0,
    this.mixReason = MixReasonKind.library,
    this.recentStyle,
    this.partOfDay = PartOfDay.evening,
    this.loadedAt,
  });

  final bool hasMusicAccess;

  /// Songs whose files are present.
  final int songCount;

  /// Folders in Library › Folders, for the "Folders" tile.
  final int folderCount;

  /// Songs with sound tags, without the long mixes (0 when the AI features are off).
  final int analysedSongCount;
  final List<HomeSong> recentlyPlayed;
  final List<HomeSong> favourites;
  final int favouriteCount;
  final List<HomePlayedSong> mostPlayed;
  final bool hasHistory;
  final HomeMoreLikeRow? moreLikeRow;
  final List<HomeMixRow> mixRows;

  /// All mixes, for "See all 8 mixes".
  final int mixCount;
  final MixReasonKind mixReason;

  /// The style most of the last played songs share ("K-pop"), or null; named in the reason line.
  final String? recentStyle;

  /// Now, for "for this evening" in the reason line.
  final PartOfDay partOfDay;

  /// When this was loaded.
  final DateTime? loadedAt;

  bool get hasNoSongs => songCount == 0;
}
