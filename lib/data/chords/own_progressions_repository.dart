import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../clock.dart';
import '../database/app_database.dart';
import '../providers.dart';
import '../queries/own_progression_queries.dart';
import 'known_progressions.dart';
import 'own_progression.dart';

/// Undo of [OwnProgressionsRepository.change]: the old name and steps are back. One that was changed
/// again or deleted since stays as it is. Nothing changes either when another one took the old name
/// or loop since: that one is returned.
typedef UndoOwnChange = Future<OwnProgression?> Function();

/// Saves the user's own chord progressions.
class OwnProgressionsRepository {
  OwnProgressionsRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  Stream<List<OwnProgression>> watchAll() => _db.watchOwnProgressions();

  /// The name must not be empty.
  Future<OwnProgression> add(String name, List<OwnStep> steps) => _db.transaction(() async {
    final now = _clock();
    final taken = {for (final own in await _db.readOwnProgressions()) own.id};
    var number = now.microsecondsSinceEpoch;
    while (taken.contains(ownProgressionIdOf(number))) {
      number++;
    }
    final added = OwnProgression(
      id: ownProgressionIdOf(number),
      name: _checkedName(name),
      steps: steps,
      createdAt: now,
    );
    await _db.putOwnProgression(added);
    return added;
  });

  /// Rules and filters follow, because the id stays. Null when name and steps are as before.
  Future<UndoOwnChange?> change(OwnProgression old, String name, List<OwnStep> steps) =>
      _db.transaction(() async {
        final all = await _db.readOwnProgressions();
        final before = _withId(all, old.id) ?? old;
        final changed = OwnProgression(
          id: before.id,
          name: _checkedName(name),
          steps: steps,
          createdAt: before.createdAt,
        );
        await _db.putOwnProgression(changed);
        return changed == before ? null : () => _undoChange(before, changed, allBefore: all);
      });

  Future<OwnProgression?> _undoChange(
    OwnProgression before,
    OwnProgression changed, {
    required List<OwnProgression> allBefore,
  }) => _db.transaction(() async {
    final all = await _db.readOwnProgressions();
    if (_withId(all, changed.id) != changed) return null;
    final loop = simplestLoopOf(before.steps);
    final clashing = all.firstWhereOrNull(
      (other) =>
          other.id != before.id &&
          !allBefore.contains(other) &&
          (other.hasNameOf(before) || isSameLoop(loop, simplestLoopOf(other.steps))),
    );
    if (clashing == null) await _db.putOwnProgression(before);
    return clashing;
  });

  static OwnProgression? _withId(List<OwnProgression> all, String id) =>
      all.firstWhereOrNull((own) => own.id == id);

  Future<void> delete(OwnProgression progression) => _db.deleteOwnProgression(progression.id);

  /// Undo of [delete].
  Future<void> putBack(OwnProgression progression) => _db.putOwnProgression(progression);

  static String _checkedName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name', 'must not be empty');
    return trimmed;
  }
}

final ownProgressionsRepositoryProvider = Provider<OwnProgressionsRepository>(
  (ref) => OwnProgressionsRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

/// The user's own progressions, the newest first, live.
final ownProgressionsProvider = StreamProvider<List<OwnProgression>>(
  (ref) => ref.watch(ownProgressionsRepositoryProvider).watchAll(),
);

/// The user's own progressions, then those of the file: for the finder and for their words on the screen.
final allProgressionsProvider = Provider<List<KnownProgression>>(
  (ref) => [
    for (final own in ref.watch(ownProgressionsProvider).value ?? const <OwnProgression>[])
      own.asKnown,
    ...ref.watch(knownProgressionsProvider),
  ],
);
