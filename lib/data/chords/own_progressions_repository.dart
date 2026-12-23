import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../clock.dart';
import '../database/app_database.dart';
import '../providers.dart';
import '../queries/own_progression_queries.dart';
import 'known_progressions.dart';
import 'own_progression.dart';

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

  /// Rules and filters follow, because the id stays.
  Future<void> change(OwnProgression old, String name, List<OwnStep> steps) =>
      _db.putOwnProgression(
        OwnProgression(
          id: old.id,
          name: _checkedName(name),
          steps: steps,
          createdAt: old.createdAt,
        ),
      );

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
