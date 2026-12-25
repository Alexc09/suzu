import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/database/reload_on_table_updates.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/analysis_queries.dart';
import 'package:music_player/data/repositories/labels_repository.dart';

/// Saves Mood and Instrument fixes from "Wrong mood?" and "Wrong instrument?", with Undo.
class FamilyFixActions {
  FamilyFixActions(this._db, this._labels);

  /// For the transaction around several fixes.
  final AppDatabase _db;
  final LabelsRepository _labels;

  /// Makes [songId] show exactly [tagsAfter] of [family]. The song's earlier
  /// fixes of the family are replaced; the returned undo puts them back.
  /// Moods equal to [aiTags] (the AI's own) need no fix, so the old ones only go.
  Future<AsyncCallback> apply(
    int songId,
    TagFamily family,
    List<String> tagsAfter, {
    List<String>? aiTags,
  }) async {
    final isAiGuess = aiTags != null && setEquals(tagsAfter.toSet(), aiTags.toSet());
    final before = await _songFixes(songId, family);
    final newFixIds = await _db.transaction(() async {
      for (final fix in before) {
        await _labels.removeTagFamilyFix(fix.id);
      }
      return [
        if (!isAiGuess)
          for (final fix in familyFixesFor(songId, family, tagsAfter))
            await _labels.addTagFamilyFix(fix),
      ];
    });
    return () => _db.transaction(() async {
      for (final id in newFixIds) {
        await _labels.removeTagFamilyFix(id);
      }
      await _restore(before);
    });
  }

  /// "Undo" on the "Fixed by you" mark: takes the sheet fixes of [family]
  /// away, so the AI's tags show again ([marksAsFixed] says which). "Not Piano" from a
  /// label page stays.
  /// The returned undo puts them back as they were, unless the family was fixed anew since.
  /// Null when there was nothing to take away (a second fast tap).
  Future<AsyncCallback?> backToAiGuess(int songId, TagFamily family) async {
    final (:removed, :keptIds) = await _db.transaction(() async {
      final removed = <TagFamilyFixRow>[];
      final keptIds = <int>{};
      for (final fix in await _songFixes(songId, family)) {
        if (marksAsFixed(tagFamilyFixOf(fix))) {
          await _labels.removeTagFamilyFix(fix.id);
          removed.add(fix);
        } else {
          keptIds.add(fix.id);
        }
      }
      return (removed: removed, keptIds: keptIds);
    });
    if (removed.isEmpty) return null;
    return () => _db.transaction(() async {
      final isFixedAnew = (await _songFixes(
        songId,
        family,
      )).any((fix) => !keptIds.contains(fix.id));
      if (isFixedAnew) return;
      for (final fix in removed) {
        await _labels.putTagFamilyFixBack(fix);
      }
    });
  }

  Future<List<TagFamilyFixRow>> _songFixes(
    int songId,
    TagFamily family,
  ) async => [
    for (final fix in await _labels.tagFamilyFixesForSong(songId))
      if (fix.family == family) fix,
  ];

  Future<void> _restore(List<TagFamilyFixRow> fixes) async {
    for (final fix in fixes) {
      await _labels.addTagFamilyFix(tagFamilyFixOf(fix));
    }
  }
}

final familyFixActionsProvider = Provider<FamilyFixActions>(
  (ref) => FamilyFixActions(
    ref.watch(databaseProvider),
    ref.watch(labelsRepositoryProvider),
  ),
);

/// Everything "Wrong mood?" or "Wrong instrument?" shows.
@immutable
class FamilyFixData {
  const FamilyFixData({
    required this.songId,
    required this.title,
    required this.artist,
    required this.scores,
    required this.view,
    required this.tuning,
  });

  final int songId;
  final String title;
  final String artist;

  /// The AI's raw scores.
  final MoodInstrumentScores scores;
  final SongFamilyTagView view;
  final LabelTuning tuning;
}

/// The sheet data for one song and family. Errors when the song has no
/// tags: the sheet only opens for tagged songs.
final familyFixDataProvider = FutureProvider.autoDispose
    .family<FamilyFixData, ({int songId, TagFamily family})>((
      ref,
      request,
    ) async {
      final db = ref.watch(databaseProvider);
      // An open sheet shows the new tags, title and artist after each change.
      reloadOnTableUpdates(ref, db, [db.songs, db.songAnalysis, db.tagFamilyFixes]);
      final tuning = ref.watch(tuningProvider).labels;
      final songId = request.songId;
      final analysis = await db.analysisQueries.analysisFor(songId);
      final song = (await ref.watch(libraryRepositoryProvider).songsByIds([
        songId,
      ])).firstOrNull;
      if (analysis == null || song == null) {
        throw StateError(
          'Song $songId has no tags; the "Wrong tag?" sheet only opens for tagged songs.',
        );
      }
      final fixes = await ref
          .watch(labelsRepositoryProvider)
          .tagFamilyFixesForSong(songId);
      final scores = moodInstrumentScoresOf(analysis);
      return FamilyFixData(
        songId: songId,
        title: song.title,
        artist: song.artist,
        scores: scores,
        view: songFamilyTagView(
          request.family,
          scores,
          [for (final fix in fixes) tagFamilyFixOf(fix)],
          tuning,
        ),
        tuning: tuning,
      );
    });
