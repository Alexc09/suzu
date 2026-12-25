import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/chords/known_progressions.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/providers.dart' show knownProgressionsProvider;
import 'progression_facts.dart';

/// How many progressions with a usual name the user's songs have, for Home's tile; see
/// [detectedProgressionCountOf].
final detectedProgressionCountProvider = Provider<int?>((ref) {
  final detected = ref.watch(detectedProgressionsProvider).value;
  return detected == null
      ? null
      : detectedProgressionCountOf(
          ref.watch(knownProgressionsProvider),
          detected.ids,
          hasWaitingSongs: detected.hasWaitingSongs,
        );
});

/// How many of [known] with a usual name are among [detectedIds]: the number on Home's tile and on the
/// page "Chord progressions". Null while nobody knows whether there is one: songs still wait for theirs
/// and none has shown up yet.
int? detectedProgressionCountOf(
  List<KnownProgression> known,
  Set<String> detectedIds, {
  required bool hasWaitingSongs,
}) {
  final count = progressionListsOf(known).named.values
      .expand((group) => group)
      .where((progression) => detectedIds.contains(progression.name))
      .length;
  return count == 0 && hasWaitingSongs ? null : count;
}
