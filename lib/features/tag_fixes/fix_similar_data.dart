import 'package:drift/drift.dart' show innerJoin;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/audio_permission_denied_exception.dart';
import 'package:music_player/platform/providers.dart';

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

/// The suggested songs in [SimilarFixRequest.songIds] order. Only the row
/// columns are read. Lives here until `lib/data/queries` has the facts
/// query (screen report).
final similarSongsProvider = FutureProvider.autoDispose
    .family<List<SimilarSong>, SimilarFixRequest>((ref, request) async {
      final db = ref.watch(databaseProvider);
      final s = db.songs;
      final a = db.songAnalysis;
      final query =
          db.selectOnly(s).join([
              innerJoin(a, a.songId.equalsExp(s.id), useColumns: false),
            ])
            ..addColumns([
              s.id,
              s.mediaStoreId,
              s.title,
              a.style1,
              a.languageCode,
              a.languageProbability,
            ])
            ..where(s.id.isIn(request.songIds));
      final byId = {
        for (final row in await query.get())
          row.read(s.id)!: SimilarSong(
            id: row.read(s.id)!,
            mediaStoreId: row.read(s.mediaStoreId)!,
            title: row.read(s.title)!,
            aiTopStyle: row.read(a.style1),
            aiLanguageCode: row.read(a.languageCode),
            aiLanguageProbability: row.read(a.languageProbability),
          ),
      };
      return [for (final id in request.songIds) ?byId[id]];
    });

/// Cover bytes for a 44 dp row cover at up to 3× density.
const int _rowArtworkSizePx = 132;

final similarSongArtworkProvider = FutureProvider.autoDispose
    .family<Uint8List?, int>((ref, mediaStoreId) async {
      try {
        return await ref
            .watch(libraryServiceProvider)
            .loadArtwork(mediaStoreId, _rowArtworkSizePx);
      } on AudioPermissionDeniedException {
        return null; // Without music access the default cover shows.
      }
    });
