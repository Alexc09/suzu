import 'dart:convert';

import 'package:drift/drift.dart';

import '../chords/own_progression.dart';
import '../database/app_database.dart';

/// The chord progressions the user made, the newest first.
extension OwnProgressionQueries on AppDatabase {
  Future<List<OwnProgression>> readOwnProgressions() async =>
      (await _newestFirst().get()).map(_ownProgressionOf).nonNulls.toList();

  Stream<List<OwnProgression>> watchOwnProgressions() =>
      _newestFirst().watch().map((rows) => rows.map(_ownProgressionOf).nonNulls.toList());

  SimpleSelectStatement<$OwnProgressionsTable, OwnProgressionRow> _newestFirst() =>
      select(ownProgressions)
        ..orderBy([(row) => OrderingTerm.desc(row.createdAt), (row) => OrderingTerm.desc(row.id)]);

  /// Adds [progression], or replaces the one with its id.
  Future<void> putOwnProgression(OwnProgression progression) =>
      into(ownProgressions).insertOnConflictUpdate(_rowOf(progression));

  Future<void> deleteOwnProgression(String id) =>
      (delete(ownProgressions)..where((row) => row.id.equals(id))).go();

  /// For a restored backup.
  Future<void> replaceOwnProgressions(Iterable<OwnProgression> progressions) async {
    await delete(ownProgressions).go();
    await batch(
      (batch) =>
          batch.insertAllOnConflictUpdate(ownProgressions, progressions.map(_rowOf).toList()),
    );
  }
}

OwnProgressionsCompanion _rowOf(OwnProgression progression) => OwnProgressionsCompanion.insert(
  id: progression.id,
  name: progression.name,
  stepsJson: ownStepsToJsonText(progression.steps),
  createdAt: progression.createdAt,
);

/// Null for steps that only a newer version of the app can read.
OwnProgression? _ownProgressionOf(OwnProgressionRow row) {
  final steps = ownStepsFromJson(jsonDecode(row.stepsJson));
  return steps == null
      ? null
      : OwnProgression(id: row.id, name: row.name, steps: steps, createdAt: row.createdAt);
}
