import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/backup/backup_providers.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/logic/track_number.dart';
import '../../data/tag_edit/song_tag_row.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/providers.dart';
import '../../platform/tag_editor_service.dart';
import 'edited_song.dart';
import 'tag_draft.dart';
import 'tag_edit_plan.dart';
import 'tag_editor_providers.dart';
import 'tag_editor_seams.dart';
import 'tag_field.dart';
import 'tag_save_service.dart';

/// Which songs the editor opens for, and the name of their list (an album's name), if any.
@immutable
class TagEditorRequest {
  const TagEditorRequest(this.songIds, {this.listName});

  final List<int> songIds;
  final String? listName;

  @override
  bool operator ==(Object other) =>
      other is TagEditorRequest && listEquals(other.songIds, songIds) && other.listName == listName;

  @override
  int get hashCode => Object.hash(Object.hashAll(songIds), listName);
}

@immutable
class TagEditorState {
  const TagEditorState({
    required this.now,
    this.isLoading = true,
    this.songs = const [],
    this.draft = const TagDraft(),
    this.backupFolderLabel,
    this.isSongListExpanded = false,
    this.savingProgress,
  });

  /// When the editor opened (the year check accepts up to next year).
  final DateTime now;
  final bool isLoading;
  final List<EditedSong> songs;
  final TagDraft draft;

  /// The backup folder's name, or null when none is chosen yet.
  final String? backupFolderLabel;
  final bool isSongListExpanded;

  /// (files written, files to write) while saving, else null.
  final (int, int)? savingProgress;

  bool get isSaving => savingProgress != null;

  TagEditLogic get logic => TagEditLogic(songs, draft, now: now);

  TagEditorState copyWith({
    bool? isLoading,
    List<EditedSong>? songs,
    TagDraft? draft,
    String? Function()? backupFolderLabel,
    bool? isSongListExpanded,
    (int, int)? Function()? savingProgress,
  }) => TagEditorState(
    now: now,
    isLoading: isLoading ?? this.isLoading,
    songs: songs ?? this.songs,
    draft: draft ?? this.draft,
    backupFolderLabel: backupFolderLabel != null ? backupFolderLabel() : this.backupFolderLabel,
    isSongListExpanded: isSongListExpanded ?? this.isSongListExpanded,
    savingProgress: savingProgress != null ? savingProgress() : this.savingProgress,
  );

  @override
  bool operator ==(Object other) =>
      other is TagEditorState &&
      other.now == now &&
      other.isLoading == isLoading &&
      listEquals(other.songs, songs) &&
      other.draft == draft &&
      other.backupFolderLabel == backupFolderLabel &&
      other.isSongListExpanded == isSongListExpanded &&
      other.savingProgress == savingProgress;

  @override
  int get hashCode => Object.hash(
    now,
    isLoading,
    Object.hashAll(songs),
    draft,
    backupFolderLabel,
    isSongListExpanded,
    savingProgress,
  );
}

/// The tag editor page (design tonal-tageditor.js): reads the songs' files, keeps what the user
/// changed, and saves through [TagSaveService].
class TagEditorViewModel extends Notifier<TagEditorState> {
  TagEditorViewModel(this.request);

  final TagEditorRequest request;

  @override
  TagEditorState build() {
    unawaited(_load());
    return TagEditorState(now: ref.read(clockProvider)());
  }

  Future<void> _load() async {
    final rows = await ref.read(libraryRepositoryProvider).songsByIds(request.songIds);
    final rowsById = {for (final row in rows) row.id: row};
    final ordered = [for (final id in request.songIds) ?rowsById[id]];
    final fileTags = await _readFileTags([for (final row in ordered) row.mediaStoreId]);
    final folder = await ref.read(backupFolderProvider).chosen();
    if (!ref.mounted) return;
    state = state.copyWith(
      isLoading: false,
      backupFolderLabel: () => folder?.label,
      songs: [for (final row in ordered) _editedSong(row, fileTags[row.mediaStoreId])],
    );
  }

  static EditedSong _editedSong(Song row, SongFileTags? read) {
    final problem = read == null ? TagFileProblem.readFailed : read.problem;
    return EditedSong(
      songId: row.id,
      mediaStoreId: row.mediaStoreId,
      listTitle: row.title,
      path: row.path,
      relativePath: row.relativePath,
      fileName: row.fileName,
      fileTags: problem == null ? read!.tags : fileTagsFromSongRow(row),
      readProblem: problem,
      pictureCount: problem == null ? read!.pictureCount : 0,
      disc: discOf(row.trackNumber),
    );
  }

  /// The tags of each file by media store id. A failed call leaves every song unread, so each
  /// one shows its database values and fails at save with "couldn't be read".
  Future<Map<int, SongFileTags>> _readFileTags(List<int> mediaStoreIds) async {
    try {
      final files = await ref.read(tagEditorServiceProvider).readTags(mediaStoreIds);
      return {for (final file in files) file.mediaStoreId: file};
    } on PlatformException {
      return const {};
    }
  }

  void _setDraft(TagDraft draft) => state = state.copyWith(draft: draft);

  void type(TagField field, String text) => _setDraft(
    state.draft.withTyped(field, text, sameText: state.logic.summaries[field]!.sameText),
  );

  void revert(TagField field) => _setDraft(state.draft.withReverted(field));

  void removeTitleJunk() {
    final suggestion = state.logic.titleSuggestion;
    if (suggestion != null) type(TagField.title, suggestion.cleanTitle);
  }

  void split(TagField field) {
    final names = state.logic.splitSuggestion(field);
    if (names != null) _setDraft(state.draft.withSplit(field, names));
  }

  void join(TagField field) {
    final logic = state.logic;
    final names = logic.shownNames(field);
    if (names == null) return;
    _setDraft(
      state.draft.withJoined(field, names, fileHasNames: logic.summaries[field]!.sameNames != null),
    );
  }

  void setSplitEach(TagField field, {required bool isOn}) =>
      _setDraft(state.draft.withSplitEach(field, isOn: isOn));

  /// "Choose an image…": Android's photo picker; the picked image becomes the new cover.
  /// Picking nothing keeps the current choice.
  Future<void> pickCover() async {
    final image = await ref.read(tagEditorServiceProvider).pickCoverImage();
    if (image != null && ref.mounted) _setDraft(state.draft.withCover(NewCover(image)));
  }

  /// "Cover in the file" / "Keep each song’s cover".
  void keepCover() => _setDraft(state.draft.withCover(null));

  /// "Remove the cover".
  void removeCover() => _setDraft(state.draft.withCover(const RemovedCover()));

  void toggleSongList() => state = state.copyWith(isSongListExpanded: !state.isSongListExpanded);

  /// Shows the backup folder picker (Settings › Backup's). True when a folder was picked.
  Future<bool> chooseBackupFolder() async {
    final isPicked = await ref.read(tagEditorSeamsProvider).chooseBackupFolder();
    if (!isPicked) return false;
    final folder = await ref.read(backupFolderProvider).chosen();
    if (ref.mounted) state = state.copyWith(backupFolderLabel: () => folder?.label);
    return true;
  }

  /// Saves the plan. The editor stays alive until the save ends, even if its page closes.
  Future<TagSaveOutcome> save() async {
    final plan = state.logic.plan();
    final keepAlive = ref.keepAlive();
    state = state.copyWith(savingProgress: () => (0, plan.changes.length));
    try {
      final outcome = await ref
          .read(tagSaveServiceProvider)
          .save(
            plan.changes,
            onProgress: (done, total) {
              if (ref.mounted) state = state.copyWith(savingProgress: () => (done, total));
            },
          );
      if (outcome is TagSaveDone && outcome.undo.isNotEmpty) {
        ref.read(tagUndoProvider.notifier).remember(outcome.undo);
      }
      if (outcome is TagSaveDone && outcome.saved.any((change) => change.newPictures != null)) {
        forgetCachedCovers(ref);
      }
      return outcome;
    } finally {
      if (ref.mounted) state = state.copyWith(savingProgress: () => null);
      keepAlive.close();
    }
  }
}

final tagEditorViewModelProvider = NotifierProvider.autoDispose
    .family<TagEditorViewModel, TagEditorState, TagEditorRequest>(TagEditorViewModel.new);
