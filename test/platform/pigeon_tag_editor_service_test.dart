import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/pigeon_tag_editor_service.dart';
import 'package:music_player/platform/tag_editor_service.dart';

/// Host API that answers like Kotlin's TagEditorBridge, with values as the codec sends them.
class _RecordingHostApi extends pg.TagEditorHostApi {
  final List<String> calls = [];
  PlatformException? accessError;

  @override
  Future<List<pg.SongFileTags>> readTags(List<int> mediaStoreIds) async {
    calls.add('read $mediaStoreIds');
    // The message codec hands back untyped lists inside the map.
    final Map<Object?, Object?> raw = {
      'ARTIST': <Object?>['Alpha', 'Beta'],
    };
    return [
      pg.SongFileTags.decode([1, raw, null]),
      pg.SongFileTags(mediaStoreId: 2, tags: {}, problem: pg.TagFileProblem.unsupportedFileType),
    ];
  }

  @override
  Future<List<int>> requestWriteAccess(List<int> mediaStoreIds) async {
    calls.add('access $mediaStoreIds');
    final error = accessError;
    if (error != null) throw error;
    return mediaStoreIds;
  }

  @override
  Future<pg.SongTagWriteResult> writeTags(pg.SongTagEdit edit) async {
    calls.add('write ${edit.mediaStoreId} ${edit.newTags}');
    return pg.SongTagWriteResult(
      mediaStoreId: edit.mediaStoreId,
      problem: edit.mediaStoreId == 2 ? pg.TagFileProblem.writeFailed : null,
    );
  }
}

void main() {
  late _RecordingHostApi hostApi;
  late PigeonTagEditorService service;

  setUp(() {
    hostApi = _RecordingHostApi();
    service = PigeonTagEditorService(hostApi: hostApi);
  });

  test('readTags turns the codec values into strings and maps the problem', () async {
    expect(await service.readTags([1, 2]), const [
      SongFileTags(
        mediaStoreId: 1,
        tags: {
          'ARTIST': ['Alpha', 'Beta'],
        },
      ),
      SongFileTags(mediaStoreId: 2, tags: {}, problem: TagFileProblem.unsupportedFileType),
    ]);
  });

  test('writeTags sends one file and returns its problem', () async {
    expect(
      await service.writeTags(1, {
        'TITLE': ['New'],
      }),
      isNull,
    );
    expect(await service.writeTags(2, {'GENRE': []}), TagFileProblem.writeFailed);
    expect(hostApi.calls, ['write 1 {TITLE: [New]}', 'write 2 {GENRE: []}']);
  });

  test('access: granted ids; another prompt showing grants nothing', () async {
    expect(await service.requestWriteAccess([1, 2]), {1, 2});
    hostApi.accessError = PlatformException(code: 'picker-busy');
    expect(await service.requestWriteAccess([1]), isEmpty);
    hostApi.accessError = PlatformException(code: 'other');
    expect(() => service.requestWriteAccess([1]), throwsA(isA<PlatformException>()));
  });

  test('every bridge problem has a Dart problem of the same name', () {
    expect(
      [for (final p in pg.TagFileProblem.values) p.name],
      [for (final p in TagFileProblem.values) p.name],
    );
  });
}
