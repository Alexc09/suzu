import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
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
  Future<TagFileProblem?> writeTags(
    int mediaStoreId,
    Map<String, List<String>> newTags, {
    List<FilePicture>? pictures,
  }) async {
    // Covers stay off until the bridge carries pictures (canEditCovers), so none arrive here.
    assert(pictures == null, 'covers need the TagEditorHostApi picture calls');
    final result = await _hostApi.writeTags(
      pg.SongTagEdit(mediaStoreId: mediaStoreId, newTags: newTags),
    );
    return _problemFromBridge(result.problem);
  }

  // TagEditorHostApi has no picture calls yet (pending Pigeon change: readPictures,
  // pickCoverImage, SongTagEdit.newPictures, SongFileTags.pictureCount; the Kotlin side is in
  // TagEditorBridge). Until then the editor hides its Cover section.
  @override
  bool get canEditCovers => false;

  @override
  Future<List<FilePicture>> readPictures(int mediaStoreId) async => const [];

  @override
  Future<FilePicture?> pickCoverImage() async => null;
}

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
};
