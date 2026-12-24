import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'picture_on_disk.dart';
import 'pigeon_system_service.dart';
import 'tag_editor_service.dart';

/// [TagEditorService] backed by the Kotlin TagEditorBridge.
class PigeonTagEditorService implements TagEditorService {
  PigeonTagEditorService({pg.TagEditorHostApi? hostApi})
    : _hostApi = hostApi ?? pg.TagEditorHostApi();

  final pg.TagEditorHostApi _hostApi;

  @override
  Future<List<SongFileTags>> readTags(List<int> mediaStoreIds) async {
    final files = await _hostApi.readTags(mediaStoreIds);
    return [
      for (final file in files)
        SongFileTags(
          mediaStoreId: file.mediaStoreId,
          tags: {
            for (final MapEntry(:key, :value) in file.tags.entries)
              key: List.unmodifiable([for (final tagValue in value) tagValue! as String]),
          },
          problem: _problemFromBridge(file.problem),
          pictureCount: file.pictureCount,
        ),
    ];
  }

  @override
  Future<Set<int>> requestWriteAccess(List<int> mediaStoreIds) async {
    try {
      return (await _hostApi.requestWriteAccess(mediaStoreIds)).toSet();
    } on PlatformException catch (error) {
      // Another system prompt is already showing: nothing was granted this time, and each file
      // is reported as not allowed.
      if (error.code == PigeonSystemService.pickerBusyCode) return const {};
      rethrow;
    }
  }

  @override
  Future<TagWriteResult> writeTags(
    int mediaStoreId,
    Map<String, List<String>> newTags, {
    List<FilePicture>? pictures,
  }) async {
    final result = await _hostApi.writeTags(
      pg.SongTagEdit(
        mediaStoreId: mediaStoreId,
        newTags: newTags,
        newPictures: pictures == null
            ? null
            : [for (final picture in pictures) _pictureToBridge(picture)],
      ),
    );
    return (problem: _problemFromBridge(result.problem), rescuedPath: result.rescuedPath);
  }

  @override
  bool get canEditCovers => true;

  @override
  Future<T> withPictures<T>(
    int mediaStoreId,
    Future<T> Function(List<FilePicture> pictures) use,
  ) async {
    final pg.SongPictureFiles files;
    try {
      files = await _hostApi.readPictures(mediaStoreId);
    } on PlatformException catch (error) {
      throw PicturesUnreadableException('$error');
    }
    try {
      return await use([
        for (final picture in files.pictures)
          PictureOnDisk(
            path: picture.path,
            sizeBytes: picture.sizeBytes,
            mimeType: picture.mimeType,
            pictureType: picture.pictureType,
            description: picture.description,
          ),
      ]);
    } finally {
      if (files.folder case final folder?) await _deleteFolder(folder);
    }
  }

  /// What stays behind is deleted at the app's next start.
  static Future<void> _deleteFolder(String path) async {
    try {
      await Directory(path).delete(recursive: true);
    } on FileSystemException catch (error) {
      debugPrint('Could not delete the pictures that were read: $error');
    }
  }

  @override
  Future<FilePicture?> pickCoverImage() async {
    try {
      final picked = await _hostApi.pickCoverImage();
      return picked == null ? null : _pictureFromBridge(picked);
    } on PlatformException catch (error) {
      // Another system screen is open: no image was picked.
      if (error.code == PigeonSystemService.pickerBusyCode) return null;
      rethrow;
    }
  }
}

pg.FilePicture _pictureToBridge(FilePicture picture) => pg.FilePicture(
  data: picture.bytes,
  mimeType: picture.mimeType,
  pictureType: picture.pictureType,
  description: picture.description,
);

FilePicture _pictureFromBridge(pg.FilePicture picture) => FilePicture(
  bytes: picture.data,
  mimeType: picture.mimeType,
  pictureType: picture.pictureType,
  description: picture.description,
);

TagFileProblem? _problemFromBridge(pg.TagFileProblem? problem) => switch (problem) {
  null => null,
  pg.TagFileProblem.unsupportedFileType => TagFileProblem.unsupportedFileType,
  pg.TagFileProblem.androidTooOld => TagFileProblem.androidTooOld,
  pg.TagFileProblem.storageNotWritable => TagFileProblem.storageNotWritable,
  pg.TagFileProblem.notEnoughSpace => TagFileProblem.notEnoughSpace,
  pg.TagFileProblem.accessDenied => TagFileProblem.accessDenied,
  pg.TagFileProblem.fileNotFound => TagFileProblem.fileNotFound,
  pg.TagFileProblem.readFailed => TagFileProblem.readFailed,
  pg.TagFileProblem.writeFailed => TagFileProblem.writeFailed,
  pg.TagFileProblem.verifyFailed => TagFileProblem.verifyFailed,
  pg.TagFileProblem.restoreFailed => TagFileProblem.restoreFailed,
  pg.TagFileProblem.brokenEarlier => TagFileProblem.brokenEarlier,
};
