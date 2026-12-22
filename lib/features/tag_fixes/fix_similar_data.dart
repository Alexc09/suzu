import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/database/reload_on_table_updates.dart';
import 'package:music_player/data/providers.dart';

import 'tag_fix.dart';

/// What "Fix similar songs too?" was opened for (spec §4.13): the fix the
/// user just made and the songs suggested for it.
@immutable
class SimilarFixRequest {
  const SimilarFixRequest({
    required this.fixedSongId,
    required this.choice,
    required this.songIds,
    required this.aiLanguageCode,
    required this.aiTopStyle,
  });

  final int fixedSongId;
  final TagChoice choice;
  final List<int> songIds;

  /// The fixed song's raw language guess ("km"), for the intro line.
  final String? aiLanguageCode;

  /// The fixed song's top style guess ("Pop---K-pop"), for the intro line.
  final String? aiTopStyle;

  @override
  bool operator ==(Object other) =>
      other is SimilarFixRequest &&
      other.fixedSongId == fixedSongId &&
      other.choice == choice &&
      listEquals(other.songIds, songIds);

  @override
  int get hashCode => Object.hash(fixedSongId, choice, Object.hashAll(songIds));
}

/// One suggested song with what the AI tagged it.
@immutable
class SimilarSong {
  const SimilarSong({
    required this.id,
    required this.mediaStoreId,
    required this.title,
    required this.aiTopStyle,
    required this.aiLanguageCode,
    required this.aiLanguageProbability,
  });

  final int id;
  final int mediaStoreId;
  final String title;
  final String? aiTopStyle;
  final String? aiLanguageCode;
  final double? aiLanguageProbability;
}

/// The suggested songs in [SimilarFixRequest.songIds] order, with the AI's
/// own guesses. Songs without tags or files are left out, also when a file goes while the sheet is
/// open.
final similarSongsProvider = FutureProvider.autoDispose
    .family<List<SimilarSong>, SimilarFixRequest>((ref, request) async {
      final db = ref.watch(databaseProvider);
      reloadOnTableUpdates(ref, db, [db.songs]);
      final songs = await ref
          .watch(libraryRepositoryProvider)
          .librarySongsByIds(request.songIds.toSet().toList());
      final facts = await ref
          .watch(songFactsRepositoryProvider)
          .factsForSongs(request.songIds);
      final byId = {
        for (final song in songs)
          if (facts[song.id] case final songFacts?)
            song.id: SimilarSong(
              id: song.id,
              mediaStoreId: song.mediaStoreId,
              title: song.title,
              aiTopStyle: songFacts.aiTopStyle,
              aiLanguageCode: songFacts.aiLanguageCode,
              aiLanguageProbability: songFacts.aiLanguageProbability,
            ),
      };
      return [for (final id in request.songIds) ?byId[id]];
    });

/// Cover size in pixels for a 44 dp row cover at up to 3× density.
const int similarSongArtworkPx = 132;
