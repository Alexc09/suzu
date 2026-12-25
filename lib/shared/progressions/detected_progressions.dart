import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/chords/library_progressions_repository.dart';
import '../../data/providers.dart' show knownProgressionsProvider;
import 'progression_facts.dart';

/// How many progressions with a usual name the user's songs have: the number on Home's tile and on the page
/// "Chord progressions". Null while nobody knows whether there is one: they are being read, or songs still
/// wait for theirs and none has shown up yet.
final detectedProgressionCountProvider = Provider<int?>((ref) {
  final library = ref.watch(libraryProgressionsProvider).value;
  if (library == null) return null;
  final named = progressionListsOf(ref.watch(knownProgressionsProvider)).named;
  final detectedIds = library.songCountsByName.keys.toSet();
  final count = named.values
      .expand((group) => group)
      .where((progression) => detectedIds.contains(progression.name))
      .length;
  return count == 0 && library.waitingSongIds.isNotEmpty ? null : count;
});
