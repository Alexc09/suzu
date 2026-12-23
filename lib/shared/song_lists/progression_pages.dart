import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/chords/own_progression.dart';
import '../progressions/open_progressions.dart';

/// The pages that lists and rules open for chord progressions. Each opens over the sheet it was opened
/// from, so what the user was setting there is still there after Back.
class ProgressionPages {
  const ProgressionPages({
    this.openAll = openChordProgressions,
    this.openEditor = openOwnProgressionEditor,
  });

  /// "Chord progressions".
  final Future<void> Function(BuildContext context) openAll;

  /// "New progression", or "Edit progression" for `edited`.
  final Future<void> Function(BuildContext context, {OwnProgression? edited}) openEditor;
}

final progressionPagesProvider = Provider<ProgressionPages>((ref) => const ProgressionPages());
