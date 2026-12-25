import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/data/repositories/sound_repository.dart';

import 'similar_songs.dart';
import 'tag_fix.dart';

/// Saves "Wrong tag?" fixes with their linked fixes and Undo, and finds the
/// songs "Fix similar songs too?" suggests (spec §6.8, §6.9).
class TagFixActions {
  TagFixActions(
    this._db,
    this._labels,
    this._sound,
    this._facts,
    this._library, {
    this.tuning = const TagFixTuning(),
  });

  /// For the transactions around several fixes and the AI's own voice guess.
  final AppDatabase _db;
  final LabelsRepository _labels;
  final SoundRepository _sound;
  final SongFactsRepository _facts;
  final LibraryRepository _library;
  final TagFixTuning tuning;

  /// Applies [choice] to [songId]. The song's earlier fixes of the touched
  /// fields are replaced; the returned undo puts them back exactly.
  Future<AsyncCallback> apply(int songId, TagChoice choice) async {
    final analysis = await _db.analysisQueries.analysisFor(songId);
    // "Mix or one piece?" needs no analysis: its rule reads only the length and the name.
    if (analysis == null && choice is! LongFileChoice) {
      throw StateError(
        'Song $songId has no tags; the "Wrong tag?" sheet only opens for tagged songs.',
      );
    }
    final plan = fixesFor(songId, choice, aiHasVocals: analysis?.hasVocals ?? false);
    final before = [
      for (final fix in await _labels.fixesForSong(songId))
        if (plan.fields.contains(fix.field)) fix,
    ];
    // Saving the same pick again would cut its link to a language (see fixesUndoneWithField).
    if (_saysTheSame(before, plan.fixes)) return () async {};
    final newFixIds = await _db.transaction(() async {
      for (final fix in before) {
        await _labels.removeFix(fix.id);
      }
      return [for (final fix in plan.fixes) await _labels.addFix(fix)];
    });
    return () => _db.transaction(() async {
      for (final id in newFixIds) {
        await _labels.removeFix(id);
      }
      for (final fix in before) {
        await _labels.addFix(_asUserFix(fix));
      }
    });
  }

  /// "Undo" on a "Fixed by you" mark: takes the song's fixes of [field] (and
  /// their linked fix) away, so the AI's guess shows again. The returned undo
  /// puts them back as they were, unless one of their fields was fixed anew since.
  /// Null when there was nothing to take away (a second fast tap).
  Future<AsyncCallback?> backToAiGuess(int songId, LabelField field) async {
    final analysis = await _db.analysisQueries.analysisFor(songId);
    final aiHasVocals = analysis?.hasVocals ?? true;
    final (:removed, :keptIds) = await _db.transaction(() async {
      final fixes = await _labels.fixesForSong(songId);
      final removed = fixesUndoneWithField(field, fixes, aiHasVocals: aiHasVocals);
      for (final fix in removed) {
        await _labels.removeFix(fix.id);
      }
      final keptIds = {for (final fix in fixes) fix.id}..removeAll(removed.map((fix) => fix.id));
      return (removed: removed, keptIds: keptIds);
    });
    if (removed.isEmpty) return null;
    final fields = {for (final fix in removed) fix.field};
    return () => _db.transaction(() async {
      final isFixedAnew = (await _labels.fixesForSong(
        songId,
      )).any((fix) => fields.contains(fix.field) && !keptIds.contains(fix.id));
      if (isFixedAnew) return;
      for (final fix in removed) {
        await _labels.putFixBack(fix);
      }
    });
  }

  /// Applies [choice] to every song of [songIds]; one undo takes them all back.
  /// In one transaction, so the pages built from tags load again once and not for every song.
  Future<AsyncCallback> applyToAll(List<int> songIds, TagChoice choice) async {
    final undos = await _db.transaction(
      () async => [for (final id in songIds) await apply(id, choice)],
    );
    return () => _db.transaction(() async {
      for (final undo in undos.reversed) {
        await undo();
      }
    });
  }

  /// Songs that probably carry the same wrong tag (spec §6.9), after the fix
  /// on [songId] was saved. Empty when the choice names a right value.
  Future<List<int>> similarSongs(int songId, TagChoice choice) async {
    if (!removesTag(choice)) return const [];
    final facts = await _loadFacts();
    final fixed = facts.where((f) => f.songId == songId).firstOrNull;
    if (fixed == null) return const [];
    return similarSongCandidates(
      fixed,
      choice,
      facts,
      rareLanguageSongLimit: tuning.rareLanguageSongLimit,
    );
  }

  Future<List<SimilarSongFacts>> _loadFacts() async {
    final mixes = await _sound.soundMixes();
    final mixBySong = {
      for (final mix in mixes)
        for (final id in mix.songIds) id: mix.mixIndex,
    };
    final facts = (await _facts.libraryFacts()).factsBySongId;
    final folderBySong = {
      for (final song in await _library.librarySongsByIds(facts.keys.toList()))
        song.id: song.relativePath,
    };
    return [
      for (final song in facts.values)
        if (folderBySong[song.songId] case final folder?)
          SimilarSongFacts(
            songId: song.songId,
            mixIndex: mixBySong[song.songId],
            folder: folder,
            aiTopStyle: song.aiTopStyle,
            aiLanguageCode: song.aiLanguageCode,
            aiLanguageProbability: song.aiLanguageProbability,
            isSungAfterFixes: song.hasVocals,
            hasStyleFix: song.fixedFields.contains(LabelField.style),
            hasLanguageFix: song.fixedFields.contains(LabelField.language),
          ),
    ];
  }
}

bool _saysTheSame(List<LabelFix> saved, List<UserLabelFix> planned) =>
    saved.length == planned.length &&
    saved.indexed.every((entry) {
      final (index, fix) = entry;
      final UserLabelFix(:field, :action, :value) = planned[index];
      return fix.field == field && fix.action == action && fix.value == value;
    });

UserLabelFix _asUserFix(LabelFix fix) =>
    UserLabelFix(songId: fix.songId, field: fix.field, action: fix.action, value: fix.value);

final tagFixActionsProvider = Provider<TagFixActions>(
  (ref) => TagFixActions(
    ref.watch(databaseProvider),
    ref.watch(labelsRepositoryProvider),
    ref.watch(soundRepositoryProvider),
    ref.watch(songFactsRepositoryProvider),
    ref.watch(libraryRepositoryProvider),
    tuning: ref.watch(tuningProvider).tagFixes,
  ),
);
