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
import '../../core/shuffle/list_source.dart';

/// What the style pages ask other parts of the app to do with songs. The app
/// fills this in at start with the player bar's `PlayerController`; the
/// default does nothing, so the Styles screens work alone in tests.
class StylesSongActions {
  const StylesSongActions({
    this.playSongs = _ignorePlay,
    this.shuffleSongs = _ignoreShuffle,
    this.playNext = _ignoreSongs,
    this.addToEndOfQueue = _ignoreSongs,
    this.addToPlaylist,
    this.openAlbum,
    this.openArtist,
    this.editTags,
    this.trimSong,
    this.isUnknownAlbum = _isBlank,
    this.isUnknownArtist = _isBlank,
  });

  /// [listName] is what "Playing from" says (the label page's name); [listKey] is the label's
  /// stored name, so "Playing from" can open the page.
  final void Function(
    List<int> songIds, {
    int startIndex,
    String? listName,
    ListSource? source,
    String? listKey,
  })
  playSongs;

  /// The Shuffle button: a plain Shuffle of the list, or the Shuffle sheet first.
  final ShuffleSongsCallback shuffleSongs;
  final void Function(List<int> songIds) playNext;
  final void Function(List<int> songIds) addToEndOfQueue;

  /// Opens the "Add to playlist" sheet. Null (not wired) hides the song menu's item.
  final void Function(BuildContext context, List<int> songIds)? addToPlaylist;

  /// Opens the album or artist page called by that name. Null hides "Go to album" / "Go to
  /// artist".
  final void Function(BuildContext context, String album)? openAlbum;
  final void Function(BuildContext context, String artist)? openArtist;

  /// Opens the tag editor for these songs, as the Library's "Edit tags". Null hides the item.
  final void Function(BuildContext context, List<int> songIds)? editTags;

  /// Song ⋮ › Trim song: opens the Trim song page for one song. Null hides the item.
  final void Function(BuildContext context, int songId)? trimSong;

  /// Whether a tag means "no album" / "no artist" (the Library's rule, passed in because
  /// features do not import each other); the menu then has no Go to item for it.
  final bool Function(String album) isUnknownAlbum;
  final bool Function(String artist) isUnknownArtist;
}

bool _isBlank(String tag) => tag.trim().isEmpty;

void _ignorePlay(
  List<int> songIds, {
  int startIndex = 0,
  String? listName,
  ListSource? source,
  String? listKey,
}) {
  // No player wired in (tests, previews): playing does nothing.
}

Future<void> _ignoreShuffle(
  BuildContext context,
  List<int> songIds, {
  String? listName,
  bool isWholeLibrary = false,
  bool withOptions = false,
  ListSource? source,
  int? listId,
  String? listKey,
}) async {
  // No player wired in (tests, previews): shuffling does nothing.
}

void _ignoreSongs(List<int> songIds) {
  // No player wired in (tests, previews).
}

final stylesSongActionsProvider = Provider<StylesSongActions>((ref) => const StylesSongActions());

/// Loads again when songs, tags, fixes or pins change (a scan, Delete from phone and its Undo, a
/// fix), so the Styles screens follow. A direct subscription, because watching a
/// `StreamProvider<void>` of these ticks did not reload it (missing_songs_styles_test).
void _reloadOnLabelTableChanges(Ref ref) {
  final db = ref.watch(databaseProvider);
  final changes = db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.songs,
          db.songAnalysis,
          db.labelFixes,
          db.tagFamilyFixes,
          db.pinnedLabels,
        ]),
      )
      .listen((_) => ref.invalidateSelf());
  ref.onDispose(changes.cancel);
}

final stylesStateProvider = FutureProvider<StylesState>((ref) async {
  final repository = ref.watch(labelsRepositoryProvider);
  // Pins the default labels once, the first time the library has tags. Before listening for
  // changes, so its own pins do not reload this load (everything below reads after it).
  await ref.read(defaultPinsSeederProvider).seedOnce();
  _reloadOnLabelTableChanges(ref);
  final songCount = await ref.watch(libraryRepositoryProvider).presentSongCount();
  final labels = await repository.libraryLabels();
  final pinned = await repository.watchPinnedLabels().first;
  final fixes = await repository.allFixes();
  final familyFixes = await repository.allTagFamilyFixes();
  final missingSongIds = await ref.watch(libraryRepositoryProvider).missingSongIds();
  return compute(_buildState, (
    songCount: songCount,
    // Every present analysed song has an entry, even with no style shown.
    analysedCount: labels.stylesBySongId.length,
    labels: labels,
    pinned: pinned,
    fixes: fixes,
    familyFixes: familyFixes,
    missingSongIds: missingSongIds,
  ));
});

StylesState _buildState(
  ({
    int songCount,
    int analysedCount,
    LibraryLabels labels,
    List<PinnedLabel> pinned,
    List<LabelFix> fixes,
    List<TagFamilyFixRow> familyFixes,
    Set<int> missingSongIds,
  })
  input,
) {
  final hidden = <LabelKey, List<int>>{};
  final removed = <LabelKey, Map<int, RemovedSong>>{};
  void note(LabelKey key, LabelFixAction action, int? songId, int fixId, [TagFamily? family]) {
    if (action == LabelFixAction.hide) (hidden[key] ??= []).add(fixId);
    if (action == LabelFixAction.remove && songId != null) {
      final songs = removed[key] ??= {};
      final song = songs[songId] ??= RemovedSong(songId: songId, fixIds: [], family: family);
      song.fixIds.add(fixId);
    }
  }

  for (final fix in input.fixes) {
    final value = fix.value;
    final kind = switch (fix.field) {
      LabelField.style => LabelKind.style,
      LabelField.language => LabelKind.language,
      _ => null,
    };
    if (kind == null || value == null) continue;
    note(LabelKey(kind, value), fix.action, fix.songId, fix.id);
  }
  for (final fix in input.familyFixes) {
    final value = fix.value;
    // "Don't tag" names no label; a mood one can name a part of the moods (`MoodPart`).
    if (value == null || fix.action == LabelFixAction.clear) continue;
    final kind = switch (fix.family) {
      TagFamily.mood => LabelKind.mood,
      TagFamily.instrument => LabelKind.instrument,
    };
    note(LabelKey(kind, value), fix.action, fix.songId, fix.id, fix.family);
  }
  final labels = input.labels;
  final state = StylesState(
    songCount: input.songCount,
    analysedSongCount: input.analysedCount,
    labels: labels,
    countByLabel: countAllLabels(labels),
    pinned: const [],
    hiddenFixIdsByLabel: const {},
    removedByLabel: const {},
  );
  // A song put back under the label by a later fix no longer counts as removed. One whose file is
  // gone is not shown; its fix stays saved, so the song comes back as removed.
  for (final entry in removed.entries) {
    entry.value.removeWhere(
      (songId, _) => input.missingSongIds.contains(songId) || state.songHasLabel(songId, entry.key),
    );
  }
  return StylesState(
    songCount: input.songCount,
    analysedSongCount: input.analysedCount,
    labels: labels,
    countByLabel: state.countByLabel,
    pinned: [for (final p in input.pinned) LabelKey(p.kind, p.label)],
    hiddenFixIdsByLabel: hidden,
    removedByLabel: {
      for (final entry in removed.entries)
        if (entry.value.isNotEmpty) entry.key: entry.value.values.toList(),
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
    await showAgain(key);
    await _labels.pin(key.kind, key.label);
  }

  /// Saves a fix of [key] with [action]: a style or language fix, or a
  /// Mood or Instrument fix.
  Future<int> _addFix(LabelKey key, LabelFixAction action, int? songId) {
    if (key.field case final field?) {
      return _labels.addFix(
        UserLabelFix(songId: songId, field: field, action: action, value: key.label),
      );
    }
    return _labels.addTagFamilyFix(
      TagFamilyFix(songId: songId, family: key.family!, action: action, value: key.label),
    );
  }

  Future<void> _removeFix(LabelKey key, int fixId) =>
      key.family == null ? _labels.removeFix(fixId) : _labels.removeTagFamilyFix(fixId);

  Future<void> unpin(LabelKey key) => _labels.unpin(key.kind, key.label);

  Future<void> togglePin(LabelKey key) async =>
      (await _readState()).isPinned(key) ? unpin(key) : pin(key);

  Future<void> movePinned(int fromIndex, int toIndex) => _labels.movePinned(fromIndex, toIndex);

  /// "Hide this label": also unpins it. The undo shows it again and puts the
  /// pin back where it was.
  Future<VoidCallback> hide(LabelKey key) async {
    final state = await _readState();
    final pinIndex = state.pinned.indexOf(key);
    if (pinIndex >= 0) await _labels.unpin(key.kind, key.label);
    final fixId = await _addFix(key, LabelFixAction.hide, null);
    return () async {
      await _removeFix(key, fixId);
      if (pinIndex >= 0) await _labels.pinAt(key.kind, key.label, pinIndex);
    };
  }

  Future<void> showAgain(LabelKey key) async {
    final fixIds = (await _readState()).hiddenFixIdsByLabel[key] ?? const <int>[];
    for (final fixId in fixIds) {
      await _removeFix(key, fixId);
    }
  }

  /// "Not K-pop" or "Not Piano": takes the song out of this label only.
  Future<VoidCallback> removeSong(int songId, LabelKey key) async {
    final fixId = await _addFix(key, LabelFixAction.remove, songId);
    return () => _removeFix(key, fixId);
  }

  /// "Put back": undoes a "Not K-pop".
  Future<void> putBack(RemovedSong removed) async {
    for (final fixId in removed.fixIds) {
      await (removed.family == null ? _labels.removeFix(fixId) : _labels.removeTagFamilyFix(fixId));
    }
  }
}

final stylesActionsProvider = Provider<StylesActions>(
  (ref) => StylesActions(
    ref.watch(labelsRepositoryProvider),
    // Listened to while it loads: a provider nobody listens to pauses, so if the tables changed
    // during the load a plain read's future would never complete.
    () async {
      final whileLoading = ref.listen(stylesStateProvider.future, (_, _) {});
      try {
        return await whileLoading.read();
      } finally {
        whileLoading.close();
      }
    },
  ),
);
