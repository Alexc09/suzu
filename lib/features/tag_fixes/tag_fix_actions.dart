import 'package:drift/drift.dart' show innerJoin;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/repositories/sound_repository.dart';

import 'similar_songs.dart';
import 'tag_fix.dart';

/// Saves "Wrong tag?" fixes with their linked fixes and Undo, and finds the
/// songs "Fix similar songs too?" suggests (spec §6.8, §6.9).
class TagFixActions {
  TagFixActions(this._db, this._labels, this._sound);

  final AppDatabase _db;
  final LabelsRepository _labels;
  final SoundRepository _sound;

  /// Applies [choice] to [songId]. The song's earlier fixes of the touched
  /// fields are replaced; the returned undo puts them back exactly.
  Future<AsyncCallback> apply(int songId, TagChoice choice) async {
    final analysis = await _db.analysisQueries.analysisFor(songId);
    if (analysis == null) {
      throw StateError(
        'Song $songId has no tags; the "Wrong tag?" sheet only opens for tagged songs.',
      );
    }
    final plan = fixesFor(songId, choice, aiHasVocals: analysis.hasVocals);
    final before = [
      for (final fix in await _labels.fixesForSong(songId))
        if (plan.fields.contains(fix.field)) fix,
    ];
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
  /// puts them back.
  Future<AsyncCallback> backToAiGuess(int songId, LabelField field) async {
    final analysis = await _db.analysisQueries.analysisFor(songId);
    final aiHasVocals = analysis?.hasVocals ?? true;
    final removed = [
      for (final fix in await _labels.fixesForSong(songId))
        if (isUndoneWithField(field, _asUserFix(fix), aiHasVocals: aiHasVocals))
          fix,
    ];
    await _db.transaction(() async {
      for (final fix in removed) {
        await _labels.removeFix(fix.id);
      }
    });
    return () => _db.transaction(() async {
      for (final fix in removed) {
        await _labels.addFix(_asUserFix(fix));
      }
    });
  }

  /// Applies [choice] to every song of [songIds]; one undo takes them all back.
  Future<AsyncCallback> applyToAll(List<int> songIds, TagChoice choice) async {
    final undos = [for (final id in songIds) await apply(id, choice)];
    return () async {
      for (final undo in undos.reversed) {
        await undo();
      }
    };
  }

  /// Songs that probably carry the same wrong tag (spec §6.9), after the fix
  /// on [songId] was saved. Empty when the choice names a right value.
  Future<List<int>> similarSongs(int songId, TagChoice choice) async {
    if (!removesTag(choice)) return const [];
    final facts = await _loadFacts();
    final fixed = facts.where((f) => f.songId == songId).firstOrNull;
    if (fixed == null) return const [];
    return similarSongCandidates(fixed, choice, facts);
  }

  Future<List<SimilarSongFacts>> _loadFacts() async {
    final mixes = await _sound.soundMixes();
    final mixBySong = {
      for (final mix in mixes)
        for (final id in mix.songIds) id: mix.mixIndex,
    };
    final labels = await _labels.libraryLabels();
    final fixes = await _db.labelQueries.allFixes();
    final styleFixed = {
      for (final f in fixes)
        if (f.field == LabelField.style && f.songId != null) f.songId!,
    };
    final languageFixed = {
      for (final f in fixes)
        if (f.field == LabelField.language && f.songId != null) f.songId!,
    };
    final vocalsFixes = <int, List<LabelFix>>{};
    for (final fix in fixes) {
      if (fix.field == LabelField.vocals && fix.songId != null) {
        (vocalsFixes[fix.songId!] ??= []).add(fix);
      }
    }
    final a = _db.songAnalysis;
    final s = _db.songs;
    final query =
        _db.selectOnly(a).join([
            innerJoin(s, s.id.equalsExp(a.songId), useColumns: false),
          ])
          ..addColumns([
            a.songId,
            a.style1,
            a.hasVocals,
            a.languageCode,
            a.languageProbability,
            s.relativePath,
          ])
          ..where(s.isMissing.equals(false));
    return [
      for (final row in await query.get())
        () {
          final songId = row.read(a.songId)!;
          var isSung = row.read(a.hasVocals)!;
          for (final fix in vocalsFixes[songId] ?? const <LabelFix>[]) {
            isSung = _isSungAfter(isSung, fix);
          }
          return SimilarSongFacts(
            songId: songId,
            mixIndex: mixBySong[songId],
            folder: row.read(s.relativePath)!,
            aiTopStyle: row.read(a.style1),
            aiLanguageCode: row.read(a.languageCode),
            aiLanguageProbability: row.read(a.languageProbability),
            isSungAfterFixes:
                isSung && labels.stylesBySongId.containsKey(songId),
            hasStyleFix: styleFixed.contains(songId),
            hasLanguageFix: languageFixed.contains(songId),
          );
        }(),
    ];
  }
}

UserLabelFix _asUserFix(LabelFix fix) => UserLabelFix(
  songId: fix.songId,
  field: fix.field,
  action: fix.action,
  value: fix.value,
);

/// Same voice rule as `computeLibraryLabels`.
bool _isSungAfter(bool isSung, LabelFix fix) {
  final isInstrumental =
      fix.action == LabelFixAction.clear ||
      (fix.action == LabelFixAction.set &&
          fix.value == VocalsValue.instrumental) ||
      (fix.action == LabelFixAction.remove && fix.value == VocalsValue.voice);
  if (isInstrumental) return false;
  if (fix.action == LabelFixAction.set && fix.value == VocalsValue.voice) {
    return true;
  }
  return isSung;
}

final tagFixActionsProvider = Provider<TagFixActions>(
  (ref) => TagFixActions(
    ref.watch(databaseProvider),
    ref.watch(labelsRepositoryProvider),
    ref.watch(soundRepositoryProvider),
  ),
);
