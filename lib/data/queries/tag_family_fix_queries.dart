import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'tag_family_fix_queries.g.dart';

/// The user's Sound and Instrument tag fixes (`tag_family_fixes`).
@DriftAccessor(tables: [TagFamilyFixes])
class TagFamilyFixQueries extends DatabaseAccessor<AppDatabase>
    with _$TagFamilyFixQueriesMixin {
  TagFamilyFixQueries(super.attachedDatabase);

  Future<int> insertFix(TagFamilyFixesCompanion fix) =>
      into(tagFamilyFixes).insert(fix);

  Future<int> deleteFix(int fixId) =>
      (delete(tagFamilyFixes)..where((f) => f.id.equals(fixId))).go();

  /// Deletes fixes that say the same thing (same song, family, action and
  /// value), so a repeated fix does not pile up rows.
  Future<int> deleteSameFixes({
    required int? songId,
    required TagFamily family,
    required LabelFixAction action,
    required String? value,
  }) {
    return (delete(tagFamilyFixes)..where(
          (f) =>
              (songId == null ? f.songId.isNull() : f.songId.equals(songId)) &
              f.family.equalsValue(family) &
              f.action.equalsValue(action) &
              (value == null ? f.value.isNull() : f.value.equals(value)),
        ))
        .go();
  }

  /// All fixes, oldest first, so later fixes win when applied in order.
  Future<List<TagFamilyFixRow>> allFixes() =>
      (select(tagFamilyFixes)..orderBy([(f) => OrderingTerm.asc(f.id)])).get();

  Future<List<TagFamilyFixRow>> fixesForSong(int songId) =>
      fixesForSongs([songId]);

  /// Fixes of [songIds], oldest first (library-wide fixes left out).
  Future<List<TagFamilyFixRow>> fixesForSongs(Iterable<int> songIds) =>
      (select(tagFamilyFixes)
            ..where((f) => f.songId.isIn(songIds))
            ..orderBy([(f) => OrderingTerm.asc(f.id)]))
          .get();
}
