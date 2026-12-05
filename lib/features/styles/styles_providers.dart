import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/labels_repository.dart';
import 'package:music_player/data/settings/settings_providers.dart';

import 'styles_state.dart';

/// What the style pages ask other parts of the app to do with songs. The app
/// fills this in at start with the player bar's `PlayerController`; the
/// default does nothing, so the Styles screens work alone in tests.
class StylesSongActions {
  const StylesSongActions({
    this.playSongs = _ignorePlay,
    this.shuffleSongs = _ignoreShuffle,
    this.playNext = _ignoreSongs,
    this.addToEndOfQueue = _ignoreSongs,
  });

  final void Function(List<int> songIds, {int startIndex}) playSongs;

  /// The Shuffle button: a plain Shuffle of the list, or the Shuffle sheet first.
  final ShuffleSongsCallback shuffleSongs;
  final void Function(List<int> songIds) playNext;
  final void Function(List<int> songIds) addToEndOfQueue;
}

void _ignorePlay(List<int> songIds, {int startIndex = 0}) {
  // No player wired in (tests, previews): playing does nothing.
}

Future<void> _ignoreShuffle(
  BuildContext context,
  List<int> songIds, {
  String? listName,
  bool isWholeLibrary = false,
  bool withOptions = false,
}) async {
  // No player wired in (tests, previews): shuffling does nothing.
}

void _ignoreSongs(List<int> songIds) {
  // No player wired in (tests, previews).
}

final stylesSongActionsProvider = Provider<StylesSongActions>(
  (ref) => const StylesSongActions(),
);

/// Ticks when songs, tags, fixes or pins change, so the Styles screens reload.
final _labelTablesChangedProvider = StreamProvider<void>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.songs,
          db.songAnalysis,
          db.labelFixes,
          db.pinnedLabels,
        ]),
      )
      .map((_) {});
});

final stylesStateProvider = FutureProvider<StylesState>((ref) async {
  ref.watch(_labelTablesChangedProvider);
  final repository = ref.watch(labelsRepositoryProvider);
  // Pins the default labels once, the first time the library has tags.
  await ref.read(defaultPinsSeederProvider).seedOnce();
  final songCount = await ref
      .watch(libraryRepositoryProvider)
      .presentSongCount();
  final labels = await repository.libraryLabels();
  final pinned = await repository.watchPinnedLabels().first;
  final fixes = await repository.allFixes();
  return compute(_buildState, (
    songCount: songCount,
    // Every present analysed song has an entry, even with no style shown.
    analysedCount: labels.stylesBySongId.length,
    labels: labels,
    pinned: pinned,
    fixes: fixes,
  ));
});

StylesState _buildState(
  ({
    int songCount,
    int analysedCount,
    LibraryLabels labels,
    List<PinnedLabel> pinned,
    List<LabelFix> fixes,
  })
  input,
) {
  final hidden = <LabelKey, int>{};
  final removed = <LabelKey, List<RemovedSong>>{};
  for (final fix in input.fixes) {
    final value = fix.value;
    final kind = switch (fix.field) {
      LabelField.style => LabelKind.style,
      LabelField.language => LabelKind.language,
      _ => null,
    };
    if (kind == null || value == null) continue;
    final key = LabelKey(kind, value);
    if (fix.action == LabelFixAction.hide) hidden[key] = fix.id;
    final songId = fix.songId;
    if (fix.action == LabelFixAction.remove && songId != null) {
      (removed[key] ??= []).add(RemovedSong(songId: songId, fixId: fix.id));
    }
  }
  // A song put back under the label by a later fix no longer counts as removed.
  final labels = input.labels;
  for (final entry in removed.entries) {
    final under = entry.key.kind == LabelKind.style
        ? (int id) =>
              labels.stylesBySongId[id]?.contains(entry.key.label) ?? false
        : (int id) => labels.languageBySongId[id] == entry.key.label;
    entry.value.removeWhere((r) => under(r.songId));
  }
  return StylesState(
    songCount: input.songCount,
    analysedSongCount: input.analysedCount,
    labels: labels,
    countByLabel: countAllLabels(labels),
    pinned: [for (final p in input.pinned) LabelKey(p.kind, p.label)],
    hiddenFixIdByLabel: hidden,
    removedByLabel: {
      for (final entry in removed.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value,
    },
  );
}

/// The Styles changes the user can make, each returning its undo where the
/// screen offers one (spec §6.23).
class StylesActions {
  StylesActions(this._labels, this._readState);

  final LabelsRepository _labels;
  final Future<StylesState> Function() _readState;

  /// Pins [key] at the end. Pinning a hidden label shows it again (spec §6.7).
  Future<void> pin(LabelKey key) async {
    final hiddenFixId = (await _readState()).hiddenFixIdByLabel[key];
    if (hiddenFixId != null) await _labels.removeFix(hiddenFixId);
    await _labels.pin(key.kind, key.label);
  }

  Future<void> unpin(LabelKey key) => _labels.unpin(key.kind, key.label);

  Future<void> togglePin(LabelKey key) async =>
      (await _readState()).isPinned(key) ? unpin(key) : pin(key);

  Future<void> movePinned(int fromIndex, int toIndex) =>
      _labels.movePinned(fromIndex, toIndex);

  /// "Hide this label": also unpins it. The undo shows it again and puts the
  /// pin back where it was.
  Future<VoidCallback> hide(LabelKey key) async {
    final state = await _readState();
    final pinIndex = state.pinned.indexOf(key);
    if (pinIndex >= 0) await _labels.unpin(key.kind, key.label);
    final fixId = await _labels.addFix(
      UserLabelFix(
        songId: null,
        field: key.field,
        action: LabelFixAction.hide,
        value: key.label,
      ),
    );
    return () async {
      await _labels.removeFix(fixId);
      if (pinIndex < 0) return;
      await _labels.pin(key.kind, key.label);
      final pinnedCount = (await _labels.watchPinnedLabels().first).length;
      if (pinIndex < pinnedCount - 1) {
        await _labels.movePinned(pinnedCount - 1, pinIndex);
      }
    };
  }

  Future<void> showAgain(LabelKey key) async {
    final fixId = (await _readState()).hiddenFixIdByLabel[key];
    if (fixId != null) await _labels.removeFix(fixId);
  }

  /// "Not K-pop": takes the song out of this label only.
  Future<VoidCallback> removeSong(int songId, LabelKey key) async {
    final fixId = await _labels.addFix(
      UserLabelFix(
        songId: songId,
        field: key.field,
        action: LabelFixAction.remove,
        value: key.label,
      ),
    );
    return () => _labels.removeFix(fixId);
  }

  /// "Put back": undoes a "Not K-pop".
  Future<void> putBack(RemovedSong removed) => _labels.removeFix(removed.fixId);
}

final stylesActionsProvider = Provider<StylesActions>(
  (ref) => StylesActions(
    ref.watch(labelsRepositoryProvider),
    () => ref.read(stylesStateProvider.future),
  ),
);
