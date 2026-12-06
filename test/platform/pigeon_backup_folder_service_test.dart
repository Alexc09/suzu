import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/backup_folder_service.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/pigeon_backup_folder_service.dart';

/// Host API that records calls and answers like Kotlin's BackupFolderBridge.
class _RecordingHostApi extends pg.BackupFolderHostApi {
  final List<String> calls = [];
  PlatformException? nextError;

  void _throwIfSet() {
    final error = nextError;
    if (error != null) throw error;
  }

  @override
  Future<String> writeFile(String treeUri, String fileName, Uint8List bytes) async {
    calls.add('write $treeUri $fileName ${bytes.length}');
    _throwIfSet();
    return fileName.replaceAll(':', '_');
  }

  @override
  Future<List<pg.FolderFileInfo>> listFiles(String treeUri) async {
    calls.add('list $treeUri');
    _throwIfSet();
    return [
      pg.FolderFileInfo(name: 'a.zip', sizeBytes: 3, modifiedAtMs: 1700000000000),
      pg.FolderFileInfo(name: 'b.zip', sizeBytes: 4, modifiedAtMs: 0),
    ];
  }

  @override
  Future<Uint8List> readFile(String treeUri, String fileName) async {
    calls.add('read $fileName');
    _throwIfSet();
    return Uint8List.fromList([1, 2]);
  }

  @override
  Future<void> deleteFile(String treeUri, String fileName) async {
    calls.add('delete $fileName');
    _throwIfSet();
  }
}

void main() {
  late _RecordingHostApi hostApi;
  late PigeonBackupFolderService service;

  setUp(() {
    hostApi = _RecordingHostApi();
    service = PigeonBackupFolderService(hostApi: hostApi);
  });

  test('passes each call through and reads the listing', () async {
    expect(await service.writeFile('tree', 'a:b.zip', Uint8List(5)), 'a_b.zip');
    expect(await service.listFiles('tree'), [
      FolderFile(
        name: 'a.zip',
        sizeBytes: 3,
        modifiedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      ),
      const FolderFile(name: 'b.zip', sizeBytes: 4),
    ]);
    expect(await service.readFile('tree', 'a.zip'), [1, 2]);
    await service.deleteFile('tree', 'a.zip');
    expect(hostApi.calls, ['write tree a:b.zip 5', 'list tree', 'read a.zip', 'delete a.zip']);
  });

  test('Kotlin error codes become BackupFolderException', () async {
    for (final failure in BackupFolderFailure.values) {
      hostApi.nextError = PlatformException(code: failure.platformCode, message: 'detail');
      await expectLater(
        service.listFiles('tree'),
        throwsA(isA<BackupFolderException>().having((e) => e.failure, 'failure', failure)),
      );
    }
    hostApi.nextError = PlatformException(code: 'something-else');
    await expectLater(service.listFiles('tree'), throwsA(isA<PlatformException>()));
  });
}
