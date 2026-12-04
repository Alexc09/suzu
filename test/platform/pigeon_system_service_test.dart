import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/pigeon_system_service.dart';

/// Host API that records calls and answers like Kotlin's SystemBridge.
class _RecordingSystemHostApi extends pg.SystemHostApi {
  final List<String> calls = [];
  pg.ExportFolder? folderToPick;
  PlatformException? nextError;

  void _throwIfSet() {
    final error = nextError;
    if (error != null) throw error;
  }

  @override
  Future<void> openAppSettings() async => calls.add('openAppSettings');

  @override
  Future<pg.ExportFolder?> pickExportFolder(String? initialRelativePath) async {
    calls.add('pick $initialRelativePath');
    _throwIfSet();
    return folderToPick;
  }

  @override
  Future<pg.SaveTextFilesResult> saveTextFiles(
    String treeUri,
    List<pg.TextFile> files,
  ) async {
    calls.add(
      'save $treeUri ${files.map((f) => '${f.fileName}=${f.utf8Text}').join(',')}',
    );
    _throwIfSet();
    return pg.SaveTextFilesResult(
      savedFileNames: [for (final f in files) f.fileName.replaceAll(':', '_')],
    );
  }

  @override
  Future<void> shareTextFiles(List<pg.TextFile> files) async {
    calls.add('share ${files.map((f) => f.fileName).join(',')}');
    _throwIfSet();
  }
}

const _treeUri =
    'content://com.android.externalstorage.documents/tree/primary%3AMusic%2FExports';

void main() {
  late _RecordingSystemHostApi hostApi;
  late PigeonSystemService service;

  setUp(() {
    hostApi = _RecordingSystemHostApi();
    service = PigeonSystemService(hostApi: hostApi);
  });

  test('passes every call through with its arguments', () async {
    await service.openAppSettings();
    await service.pickExportFolder(initialRelativePath: 'Music/Exports');
    await service.pickExportFolder();
    await service.saveTextFiles(_treeUri, const [
      TextFile(fileName: 'a.m3u8', utf8Text: '#EXTM3U'),
    ]);
    await service.shareTextFiles(const [
      TextFile(fileName: 'a.m3u8', utf8Text: '#EXTM3U'),
      TextFile(fileName: 'b.txt', utf8Text: 'hi'),
    ]);

    expect(hostApi.calls, [
      'openAppSettings',
      'pick Music/Exports',
      'pick null',
      'save $_treeUri a.m3u8=#EXTM3U',
      'share a.m3u8,b.txt',
    ]);
  });

  test('picked folder converts every field; cancel is null', () async {
    expect(await service.pickExportFolder(), isNull);

    hostApi.folderToPick = pg.ExportFolder(
      treeUri: _treeUri,
      storageRoot: 'primary',
      relativePath: 'Music/Exports',
      label: 'Exports',
    );
    expect(
      await service.pickExportFolder(),
      const ExportFolder(
        treeUri: _treeUri,
        storageRoot: 'primary',
        relativePath: 'Music/Exports',
        label: 'Exports',
      ),
    );
  });

  test('save returns the names Kotlin wrote under', () async {
    final result = await service.saveTextFiles(_treeUri, const [
      TextFile(fileName: 'Mix: K-Pop.m3u', utf8Text: ''),
    ]);
    expect(result.savedFileNames, ['Mix_ K-Pop.m3u']);
  });

  test('a busy picker becomes a StateError', () {
    hostApi.nextError = PlatformException(
      code: PigeonSystemService.pickerBusyCode,
    );
    expect(service.pickExportFolder(), throwsStateError);
  });

  test('Kotlin export error codes become FileExportException', () async {
    for (final failure in FileExportFailure.values) {
      hostApi.nextError = PlatformException(
        code: failure.platformCode,
        message: 'detail',
        details: failure == FileExportFailure.writeFailed
            ? ['a.m3u8']
            : <String>[],
      );
      await expectLater(
        service.saveTextFiles(_treeUri, const []),
        throwsA(
          isA<FileExportException>()
              .having((e) => e.failure, 'failure', failure)
              .having((e) => e.message, 'message', 'detail')
              .having(
                (e) => e.savedFileNames,
                'savedFileNames',
                failure == FileExportFailure.writeFailed ? ['a.m3u8'] : isEmpty,
              ),
        ),
      );
      await expectLater(
        service.shareTextFiles(const []),
        throwsA(isA<FileExportException>()),
      );
    }
  });

  test('error codes match the Kotlin constants in SystemBridge', () {
    expect(FileExportFailure.values.map((f) => f.platformCode), [
      'invalid-file-name',
      'export-folder-unavailable',
      'export-write-failed',
    ]);
    expect(PigeonSystemService.pickerBusyCode, 'picker-busy');
  });

  test('other platform errors pass through unchanged', () {
    hostApi.nextError = PlatformException(code: 'something-else');
    expect(
      service.saveTextFiles(_treeUri, const []),
      throwsA(isA<PlatformException>()),
    );
  });
}
