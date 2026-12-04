import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'label_queries.g.dart';

/// User label fixes and the labels pinned to the Styles tab.
@DriftAccessor(tables: [LabelFixes, PinnedLabels])
class LabelQueries extends DatabaseAccessor<AppDatabase>
    with _$LabelQueriesMixin {
  LabelQueries(super.attachedDatabase);

  Future<int> insertFix(LabelFixesCompanion fix) => into(labelFixes).insert(fix);

  Future<int> deleteFix(int fixId) =>
      (delete(labelFixes)..where((f) => f.id.equals(fixId))).go();

  /// Deletes fixes that say the same thing as [fix] (same song, field,
  /// action and value), so a repeated fix does not pile up rows.
  Future<int> deleteSameFixes({
    required int? songId,
    required LabelField field,
    required LabelFixAction action,
    required String? value,
  }) {
    return (delete(labelFixes)
          ..where((f) =>
              (songId == null ? f.songId.isNull() : f.songId.equals(songId)) &
              f.field.equalsValue(field) &
              f.action.equalsValue(action) &
              (value == null ? f.value.isNull() : f.value.equals(value))))
        .go();
  }

  /// All fixes, oldest first, so later fixes win when applied in order.
  Future<List<LabelFix>> allFixes() => (select(labelFixes)
        ..orderBy([(f) => OrderingTerm.asc(f.id)]))
      .get();

  Future<List<LabelFix>> fixesForSong(int songId) => (select(labelFixes)
        ..where((f) => f.songId.equals(songId))
        ..orderBy([(f) => OrderingTerm.asc(f.id)]))
      .get();

  /// Fixes of [songIds], oldest first (library-wide fixes left out).
  Future<List<LabelFix>> fixesForSongs(Iterable<int> songIds) =>
      (select(labelFixes)
            ..where((f) => f.songId.isIn(songIds))
            ..orderBy([(f) => OrderingTerm.asc(f.id)]))
          .get();

  Stream<List<PinnedLabel>> watchPinnedLabels() => (select(pinnedLabels)
        ..orderBy([(p) => OrderingTerm.asc(p.position)]))
      .watch();

  Future<List<PinnedLabel>> pinnedLabelsInOrder() => (select(pinnedLabels)
        ..orderBy([(p) => OrderingTerm.asc(p.position)]))
      .get();

  Future<void> insertPinned(LabelKind kind, String label, int position) =>
      into(pinnedLabels).insert(
          PinnedLabelsCompanion.insert(
              kind: kind, label: label, position: position),
          mode: InsertMode.insertOrIgnore);

  Future<int> deletePinned(LabelKind kind, String label) =>
      (delete(pinnedLabels)
            ..where((p) => p.kind.equalsValue(kind) & p.label.equals(label)))
          .go();

  Future<void> writePinnedPositions(List<int> pinnedIdsInOrder) {
    return batch((b) {
      for (var i = 0; i < pinnedIdsInOrder.length; i++) {
        b.update(pinnedLabels, PinnedLabelsCompanion(position: Value(i)),
            where: (p) => p.id.equals(pinnedIdsInOrder[i]));
      }
    });
  }
}
