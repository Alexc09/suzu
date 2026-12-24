import 'dart:async';

import 'package:flutter/services.dart';

import 'tag_editor_service.dart';

/// In-memory [TagEditorService] for tests and screen work. Behaves like the Kotlin side: files by
/// media store id, a write changes only the given keys (an empty list removes the tag), each file
/// is fully saved or left as it was, and a file needs write access before it can change.
class FakeTagEditorService implements TagEditorService {
  /// The tags in each file. A song without an entry has no file ([TagFileProblem.fileNotFound]).
  final Map<int, Map<String, List<String>>> files = {};

  /// Files that can't be read or changed, and why (file type, SD card, Android version).
  final Map<int, TagFileProblem> readProblems = {};

  /// Files whose write breaks off with an error that is no [TagFileProblem].
  final Set<int> throwingWrites = {};

  /// Files whose next write fails, and why. Each one fails once.
  final Map<int, TagFileProblem> nextWriteProblems = {};

  /// The pictures in each file (covers), byte for byte.
  final Map<int, List<FilePicture>> pictures = {};

  /// Files whose pictures can't be read.
  final Set<int> unreadablePictures = {};

  /// What the photo picker returns next; null means the user picked nothing.
  FilePicture? nextPickedImage;

  /// When false, the user says no to the access prompt.
  bool allowsAccess = true;

  final Set<int> _granted = {};

  /// Every call, in order, for tests to check ("read 1,2", "access 1,2", "write 1 {…}").
  final List<String> calls = [];

  void addFile(int mediaStoreId, Map<String, List<String>> tags) => files[mediaStoreId] = {
    for (final entry in tags.entries) entry.key: [...entry.value],
  };

  @override
  Future<List<SongFileTags>> readTags(List<int> mediaStoreIds) async {
    calls.add('read ${mediaStoreIds.join(',')}');
    return [
      for (final id in mediaStoreIds)
        if (readProblems[id] case final problem?)
          SongFileTags(mediaStoreId: id, tags: const {}, problem: problem)
        else if (files[id] case final tags?)
          SongFileTags(
            mediaStoreId: id,
            tags: {for (final entry in tags.entries) entry.key: List.unmodifiable(entry.value)},
            pictureCount: pictures[id]?.length ?? 0,
          )
        else
          SongFileTags(mediaStoreId: id, tags: const {}, problem: TagFileProblem.fileNotFound),
    ];
  }

  @override
  Future<Set<int>> requestWriteAccess(List<int> mediaStoreIds) async {
    calls.add('access ${mediaStoreIds.join(',')}');
    if (!allowsAccess) return const {};
    _granted.addAll(mediaStoreIds);
    return mediaStoreIds.toSet();
  }

  @override
  Future<TagWriteResult> writeTags(
    int mediaStoreId,
    Map<String, List<String>> newTags, {
    List<FilePicture>? pictures,
  }) async {
    await writeGate?.future;
    if (throwingWrites.contains(mediaStoreId)) throw PlatformException(code: 'IOException');
    return (problem: _write(mediaStoreId, newTags, pictures), rescuedPath: rescuedPath);
  }

  /// When set, a write waits for it.
  Completer<void>? writeGate;

  /// Where a song is after a `restoreFailed` in [nextWriteProblems].
  String? rescuedPath;

  TagFileProblem? _write(
    int mediaStoreId,
    Map<String, List<String>> newTags,
    List<FilePicture>? pictures,
  ) {
    calls.add('write $mediaStoreId $newTags${pictures == null ? '' : ' pictures $pictures'}');
    final refused = readProblems[mediaStoreId];
    if (refused != null) return refused;
    if (!_granted.contains(mediaStoreId)) return TagFileProblem.accessDenied;
    final file = files[mediaStoreId];
    if (file == null) return TagFileProblem.fileNotFound;
    final failure = nextWriteProblems.remove(mediaStoreId);
    if (failure != null) return failure;
    for (final MapEntry(:key, :value) in newTags.entries) {
      if (value.isEmpty) {
        file.remove(key);
      } else {
        file[key] = [...value];
      }
    }
    if (pictures != null) this.pictures[mediaStoreId] = [...pictures];
    return null;
  }

  /// False acts like the bridge before it carries pictures: the Cover section hides.
  @override
  bool canEditCovers = true;

  @override
  Future<T> withPictures<T>(
    int mediaStoreId,
    Future<T> Function(List<FilePicture> pictures) use,
  ) async {
    calls.add('read pictures $mediaStoreId');
    if (!files.containsKey(mediaStoreId) || unreadablePictures.contains(mediaStoreId)) {
      throw PicturesUnreadableException('no pictures for $mediaStoreId');
    }
    return use([...?pictures[mediaStoreId]]);
  }

  @override
  Future<FilePicture?> pickCoverImage() async {
    calls.add('pick image');
    return nextPickedImage;
  }
}
