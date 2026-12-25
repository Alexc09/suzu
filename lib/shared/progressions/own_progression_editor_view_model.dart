import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/chords/chords_settings.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/chords/own_progression.dart';
import '../../data/chords/own_progressions_repository.dart';
import '../../data/providers.dart' show knownProgressionsProvider;

/// The most letters of a progression's name.
const int mostOwnNameLetters = 40;

/// How many songs repeat the loop being typed.
sealed class LoopSongs {
  const LoopSongs();
}

/// The loop can't be saved, so nobody asks.
class LoopSongsNotAsked extends LoopSongs {
  const LoopSongsNotAsked();
}

class LoopSongsCounting extends LoopSongs {
  const LoopSongsCounting();
}

class LoopSongsCounted extends LoopSongs {
  const LoopSongsCounted(this.count);
  final int count;
}

class LoopSongsFailed extends LoopSongs {
  const LoopSongsFailed();
}

@immutable
class OwnProgressionDraft {
  const OwnProgressionDraft({
    required this.name,
    required this.steps,
    required this.pickedIndex,
    required this.check,
    this.songs = const LoopSongsNotAsked(),
    this.isSaving = false,
  });

  /// As typed.
  final String name;
  final List<OwnStep> steps;

  /// The step that the buttons change and the delete key removes; null without steps.
  final int? pickedIndex;
  final OwnLoopCheck check;
  final LoopSongs songs;

  /// Being saved or deleted.
  final bool isSaving;

  bool get hasName => name.trim().isNotEmpty;
  bool get isFull => steps.length >= mostOwnSteps;
  bool get canSave => check is OwnLoopIsFree && hasName && !isSaving;

  OwnStep? get pickedStep => switch (pickedIndex) {
    final index? => steps[index],
    null => null,
  };

  OwnProgressionDraft copyWith({
    String? name,
    int? pickedIndex,
    OwnLoopCheck? check,
    LoopSongs? songs,
    bool? isSaving,
  }) => OwnProgressionDraft(
    name: name ?? this.name,
    steps: steps,
    pickedIndex: pickedIndex ?? this.pickedIndex,
    check: check ?? this.check,
    songs: songs ?? this.songs,
    isSaving: isSaving ?? this.isSaving,
  );
}

/// [undo] is null for a new one, and when nothing changed.
typedef SavedOwnProgression = ({UndoOwnChange? undo});

/// The page "New progression", or "Edit progression" for [edited].
class OwnProgressionEditor extends Notifier<OwnProgressionDraft> {
  OwnProgressionEditor(this.edited);

  final OwnProgression? edited;

  /// Goes up with each count, so an older one knows that nobody waits for it.
  int _lastCount = 0;

  @override
  OwnProgressionDraft build() {
    ref.listen(ownProgressionsProvider, (_, _) => _checkAgain());
    ref.onDispose(() => _lastCount++);
    final steps = edited?.steps ?? const <OwnStep>[];
    final check = _checkOf(steps);
    if (check is OwnLoopIsFree) Future.microtask(_countSongs);
    return OwnProgressionDraft(
      name: edited?.name ?? '',
      steps: steps,
      pickedIndex: steps.isEmpty ? null : steps.length - 1,
      check: check,
      songs: _songsBefore(check),
    );
  }

  /// Something would be lost on Back.
  bool get hasChanges =>
      state.name.trim() != (edited?.name ?? '') ||
      !listEquals(state.steps, edited?.steps ?? const <OwnStep>[]);

  void setName(String name) => state = state.copyWith(name: name);

  void addStep(int number) {
    if (state.isFull) return;
    _setSteps([...state.steps, OwnStep(number)], state.steps.length);
  }

  void pick(int index) => state = state.copyWith(pickedIndex: index);

  void removePicked() {
    final index = state.pickedIndex;
    if (index == null) return;
    final left = [...state.steps]..removeAt(index);
    _setSteps(left, left.isEmpty ? null : index.clamp(0, left.length - 1));
  }

  void setAccidental(int accidental) => _changePicked((step) => step.withAccidental(accidental));

  void setQuality({required bool? isMinor}) =>
      _changePicked((step) => step.withQuality(isMinor: isMinor));

  void _changePicked(OwnStep Function(OwnStep step) change) {
    final index = state.pickedIndex;
    if (index == null) return;
    final changed = change(state.steps[index]);
    if (changed == state.steps[index]) return;
    _setSteps([...state.steps]..[index] = changed, index);
  }

  void _setSteps(List<OwnStep> steps, int? pickedIndex) {
    final check = _checkOf(steps);
    _lastCount++;
    state = OwnProgressionDraft(
      name: state.name,
      steps: List.unmodifiable(steps),
      pickedIndex: pickedIndex,
      check: check,
      songs: _songsBefore(check),
    );
    if (check is OwnLoopIsFree) _countSongs();
  }

  /// The user's own ones came in, or changed. While saving, the change is this one.
  void _checkAgain() {
    if (state.isSaving) return;
    final check = _checkOf(state.steps);
    if (check is OwnLoopIsFree && state.check is OwnLoopIsFree) return;
    _lastCount++;
    state = state.copyWith(check: check, songs: _songsBefore(check));
    if (check is OwnLoopIsFree) _countSongs();
  }

  static LoopSongs _songsBefore(OwnLoopCheck check) =>
      check is OwnLoopIsFree ? const LoopSongsCounting() : const LoopSongsNotAsked();

  OwnLoopCheck _checkOf(List<OwnStep> steps) => checkOwnLoop(
    steps,
    known: ref.read(knownProgressionsProvider),
    own: ref.read(ownProgressionsProvider).value ?? const [],
    exceptId: edited?.id,
  );

  Future<void> _countSongs() async {
    if (!ref.mounted) return;
    final thisCount = ++_lastCount;
    LoopSongs songs;
    try {
      final count = await ref
          .read(libraryProgressionsRepositoryProvider)
          .countSongsWith(
            state.steps,
            ref.read(chordsSettingsProvider).model,
            replacesId: edited?.id,
            isCancelled: () => thisCount != _lastCount,
          );
      if (count == null) return;
      songs = LoopSongsCounted(count);
    } on Object catch (error, stack) {
      debugPrint('Songs with the typed loop: $error\n$stack');
      songs = const LoopSongsFailed();
    }
    if (ref.mounted && thisCount == _lastCount) state = state.copyWith(songs: songs);
  }

  /// Null when it did not work; the draft stays.
  Future<SavedOwnProgression?> save() async {
    UndoOwnChange? undo;
    final isSaved = await _store((own) async {
      final edited = this.edited;
      if (edited == null) {
        await own.add(state.name, state.steps);
      } else {
        undo = await own.change(edited, state.name, state.steps);
      }
    });
    return isSaved ? (undo: undo) : null;
  }

  /// False when it did not work; the draft stays.
  Future<bool> delete() => _store((own) => own.delete(edited!));

  Future<bool> _store(Future<void> Function(OwnProgressionsRepository own) change) async {
    state = state.copyWith(isSaving: true);
    try {
      await change(ref.read(ownProgressionsRepositoryProvider));
      return true;
    } on Object catch (error, stack) {
      debugPrint('Own chord progression: $error\n$stack');
      if (ref.mounted) state = state.copyWith(isSaving: false);
      return false;
    }
  }
}

final ownProgressionEditorProvider = NotifierProvider.autoDispose
    .family<OwnProgressionEditor, OwnProgressionDraft, OwnProgression?>(OwnProgressionEditor.new);
