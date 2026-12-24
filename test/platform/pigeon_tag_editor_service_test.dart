import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/pigeon_tag_editor_service.dart';
import 'package:music_player/platform/tag_editor_service.dart';

/// Host API that answers like Kotlin's TagEditorBridge, with values as the codec sends them.
class _RecordingHostApi extends pg.TagEditorHostApi {
  final List<String> calls = [];
  PlatformException? accessError;
  PlatformException? pickError;
  pg.SongTagEdit? lastEdit;

  @override
  Future<List<pg.SongFileTags>> readTags(List<int> mediaStoreIds) async {
    calls.add('read $mediaStoreIds');
    // The message codec hands back untyped lists inside the map.
    final Map<Object?, Object?> raw = {
      'ARTIST': <Object?>['Alpha', 'Beta'],
    };
    return [
      pg.SongFileTags.decode([1, raw, null, 2]),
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
    lastEdit = edit;
    calls.add('write ${edit.mediaStoreId} ${edit.newTags}');
    return pg.SongTagWriteResult(
      mediaStoreId: edit.mediaStoreId,
      problem: edit.mediaStoreId == 2 ? pg.TagFileProblem.writeFailed : null,
    );
  }

  /// What Kotlin leaves for a song's pictures; null when the song can't be read.
  pg.SongPictureFiles? pictureFiles;

  @override
  Future<pg.SongPictureFiles> readPictures(int mediaStoreId) async =>
      pictureFiles ?? (throw PlatformException(code: 'read-failed'));

  @override
  Future<pg.FilePicture?> pickCoverImage() async {
    final error = pickError;
    if (error != null) throw error;
    return _bridgePicture;
  }
}

final _bridgePicture = pg.FilePicture(
  data: Uint8List.fromList([1, 2, 3]),
  mimeType: 'image/png',
  pictureType: 'Front Cover',
  description: 'front',
);

final _picture = FilePicture(
  bytes: Uint8List.fromList([1, 2, 3]),
  mimeType: 'image/png',
  description: 'front',
);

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
        pictureCount: 2,
      ),
      SongFileTags(mediaStoreId: 2, tags: {}, problem: TagFileProblem.unsupportedFileType),
    ]);
  });

  test('writeTags sends one file and returns its problem', () async {
    expect(
      (await service.writeTags(1, {
        'TITLE': ['New'],
      })).problem,
      isNull,
    );
    expect((await service.writeTags(2, {'GENRE': []})).problem, TagFileProblem.writeFailed);
    expect(hostApi.calls, ['write 1 {TITLE: [New]}', 'write 2 {GENRE: []}']);
  });

  test('covers: the bridge carries pictures both ways', () async {
    expect(service.canEditCovers, isTrue);
    expect(await service.pickCoverImage(), _picture);

    await service.writeTags(1, {}, pictures: [_picture]);
    expect(hostApi.lastEdit!.newPictures, [_bridgePicture]);
    await service.writeTags(1, {}, pictures: const []);
    expect(hostApi.lastEdit!.newPictures, isEmpty, reason: 'empty removes the cover');
    await service.writeTags(1, {});
    expect(hostApi.lastEdit!.newPictures, isNull, reason: 'null keeps the pictures');
  });

  group('the pictures of a song come as files', () {
    late Directory folder;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('picture-files-');
      final bytes = [
        [1, 2, 3],
        [4, 5],
      ];
      hostApi.pictureFiles = pg.SongPictureFiles(
        folder: folder.path,
        pictures: [
          for (final (index, content) in bytes.indexed)
            pg.PictureFile(
              path: (File('${folder.path}/$index')..writeAsBytesSync(content)).path,
              sizeBytes: content.length,
              mimeType: 'image/png',
              pictureType: 'Front Cover',
              description: 'front',
            ),
        ],
      );
    });
    tearDown(() {
      if (folder.existsSync()) folder.deleteSync(recursive: true);
    });

    test('they are read one by one, only when asked for, and deleted after use', () async {
      final kept = await service.withPictures(1, (pictures) async {
        expect(pictures, hasLength(2));
        // The first can be read when the second is gone already: nothing was read ahead.
        File('${folder.path}/1').deleteSync();
        return pictures.first.inMemory();
      });
      expect(kept, _picture);
      expect(folder.existsSync(), isFalse);
    });

    test('they are deleted after a failure too', () async {
      await expectLater(
        service.withPictures<void>(1, (_) async => throw StateError('broken')),
        throwsStateError,
      );
      expect(folder.existsSync(), isFalse);
    });

    test('a file that is gone or cut short is an error, never fewer pictures', () async {
      Future<void> readAll() => service.withPictures(1, (pictures) async {
        for (final picture in pictures) {
          picture.bytes;
        }
      });
      File('${folder.path}/1').writeAsBytesSync([4]);
      await expectLater(readAll(), throwsA(isA<PicturesUnreadableException>()));
      expect(folder.existsSync(), isFalse);
      await expectLater(readAll(), throwsA(isA<PicturesUnreadableException>()));
    });

    test('a song that can’t be read is an error; one without pictures has none', () async {
      hostApi.pictureFiles = null;
      await expectLater(
        service.withPictures(1, (pictures) async => pictures),
        throwsA(isA<PicturesUnreadableException>()),
      );
      hostApi.pictureFiles = pg.SongPictureFiles(pictures: []);
      expect(await service.withPictures(1, (pictures) async => pictures), isEmpty);
    });
  });

  test('picking while another system screen is open picks nothing', () async {
    hostApi.pickError = PlatformException(code: 'picker-busy');
    expect(await service.pickCoverImage(), isNull);
    hostApi.pickError = PlatformException(code: 'other');
    expect(() => service.pickCoverImage(), throwsA(isA<PlatformException>()));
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
