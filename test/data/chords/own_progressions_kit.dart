import 'package:music_player/data/chords/own_progression.dart';

/// A made-up one of the user, [steps] as in `chord_progressions.json`. Its id follows from [name].
OwnProgression ownProgression(String name, List<String> steps) => OwnProgression(
  id: 'own-${name.toLowerCase().replaceAll(' ', '')}',
  name: name,
  steps: [for (final step in steps) OwnStep.fromJson(step)!],
  createdAt: DateTime(2026),
);
