import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/models.dart';

const _folder = ExportFolder(
  treeUri:
      'content://com.android.externalstorage.documents/tree/primary%3AMusic',
  storageRoot: 'primary',
  relativePath: 'Music',
  label: 'Music',
);

void main() {
  late FakeSystemService service;

  setUp(() => service = FakeSystemService());

  test('records settings opens and picker requests', () async {
    await service.openAppSettings();
    expect(
      await service.pickExportFolder(initialRelativePath: 'Music'),
      isNull,
    );
    service.folderToPick = _folder;
    expect(await service.pickExportFolder(), _folder);

    expect(service.appSettingsOpenCount, 1);
    expect(service.pickRequests, ['Music', null]);
  });

  test('saving the same name again replaces the file', () async {
    await service.saveTextFiles(_folder.treeUri, const [
      TextFile(fileName: 'a.m3u8', utf8Text: 'old'),
      TextFile(fileName: 'b.m3u8', utf8Text: 'b'),
    ]);
    final result = await service.saveTextFiles(_folder.treeUri, const [
      TextFile(fileName: 'a.m3u8', utf8Text: 'new'),
    ]);

    expect(result.savedFileNames, ['a.m3u8']);
    expect(service.savedFilesByFolder[_folder.treeUri], {
      'a.m3u8': 'new',
      'b.m3u8': 'b',
    });
  });

  test(
    'unusable or repeated names are rejected before anything is written',
    () async {
      for (final names in [
        [''],
        ['..'],
        ['a.txt', 'a.txt'],
      ]) {
        await expectLater(
          service.saveTextFiles(_folder.treeUri, [
            for (final name in names) TextFile(fileName: name, utf8Text: ''),
          ]),
          throwsA(
            isA<FileExportException>().having(
              (e) => e.failure,
              'failure',
              FileExportFailure.invalidFileName,
            ),
          ),
        );
      }
      expect(service.savedFilesByFolder, isEmpty);
    },
  );

  test('a set failure is thrown once', () async {
    service.nextExportFailure = const FileExportException(
      FileExportFailure.folderUnavailable,
      'access taken back',
    );
    await expectLater(
      service.shareTextFiles(const [TextFile(fileName: 'a.txt', utf8Text: '')]),
      throwsA(isA<FileExportException>()),
    );
    await service.shareTextFiles(const [
      TextFile(fileName: 'a.txt', utf8Text: ''),
    ]);
    expect(service.shares, hasLength(1));
  });

  test('sharing nothing fails like the real one', () {
    expect(
      service.shareTextFiles(const []),
      throwsA(isA<FileExportException>()),
    );
  });
}
