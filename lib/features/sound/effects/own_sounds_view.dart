import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/sound/effects_controller.dart';

/// What is open in the sheet "EQ & FX" for the user's own sounds: one thing at a time.
enum OwnSoundsStep {
  none,

  /// The save step under the bar.
  saving,

  /// The list behind "Edit", in place of the chips.
  editing,
}

@immutable
class OwnSoundsView {
  const OwnSoundsView({
    required this.order,
    this.step = OwnSoundsStep.none,
    this.isAdding = false,
    this.renamingId,
  });

  /// The ids of Your sounds as they stand in the sheet. A deleted one keeps its place for Undo.
  final List<String> order;
  final OwnSoundsStep step;

  /// The save step was opened by "Add your own sound": it always makes a new sound, and stays open
  /// with nothing to save.
  final bool isAdding;

  /// The sound in the list whose row is a name field.
  final String? renamingId;

  bool get isSaving => step == OwnSoundsStep.saving;
  bool get isRenaming => renamingId != null;
  bool get isEditing => step == OwnSoundsStep.editing;

  List<OwnSound> inOrder(OwnSounds sounds) => [for (final id in order) ?sounds.byId(id)];
}

/// Forgotten when the sheet closes. The order is the one of when it opened, so that a tap never moves
/// a chip; only a sound just saved goes first.
class OwnSoundsViewModel extends Notifier<OwnSoundsView> {
  @override
  OwnSoundsView build() {
    ref
      ..listen(ownSoundsProvider, (_, sounds) => _follow(sounds))
      ..listen(effectsSummaryProvider.select((summary) => summary.saveMode), (_, mode) {
        if (mode == SaveMode.nothingNew && state.isSaving && !state.isAdding) close();
      });
    return OwnSoundsView(order: _idsOf(ref.read(ownSoundsProvider)));
  }

  static List<String> _idsOf(OwnSounds sounds) => [for (final sound in sounds.all) sound.id];

  void _follow(OwnSounds sounds) {
    final added = _idsOf(sounds).where((id) => !state.order.contains(id));
    final isListGone = state.isEditing && sounds.all.isEmpty;
    state = OwnSoundsView(
      order: [...added, ...state.order],
      step: isListGone ? OwnSoundsStep.none : state.step,
      isAdding: state.isAdding,
      renamingId: sounds.byId(state.renamingId)?.id,
    );
  }

  void _show(OwnSoundsStep step, {String? renamingId}) =>
      state = OwnSoundsView(order: state.order, step: step, renamingId: renamingId);

  void toggleSaving() => _show(state.isSaving ? OwnSoundsStep.none : OwnSoundsStep.saving);

  void startAdding() =>
      state = OwnSoundsView(order: state.order, step: OwnSoundsStep.saving, isAdding: true);

  void toggleEditing() => _show(state.isEditing ? OwnSoundsStep.none : OwnSoundsStep.editing);

  void rename(String id) => _show(OwnSoundsStep.editing, renamingId: id);

  void stopRenaming() => _show(OwnSoundsStep.editing);

  void close() => _show(OwnSoundsStep.none);

  /// The save step is done; [id] was saved into, if it is not a new one.
  void finishSaving({String? id}) => state = OwnSoundsView(
    order: id == null ? state.order : [id, ...state.order.where((other) => other != id)],
  );
}

final ownSoundsViewProvider = NotifierProvider.autoDispose<OwnSoundsViewModel, OwnSoundsView>(
  OwnSoundsViewModel.new,
);
