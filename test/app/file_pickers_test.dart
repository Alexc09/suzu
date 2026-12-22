import 'dart:io';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/features/playlists/import/playlist_file_picker.dart';
import 'package:music_player/features/settings/backup/backup_file_picker.dart';
import 'package:music_player/features/settings/saved_tags_file_picker.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/file_picker_service.dart';

const _address = 'content://documents/document/7';
const _copyChannel = 'dev.flutter.pigeon.music_player.PickedFileHostApi.copyPickedFile';

/// Android's side of the file_picker package: by default it copies the whole picked file into the
/// app's cache.
class _AndroidPicker extends FilePickerPlatform {
  int? sizeBytes;
  PlatformException? error;
  bool isCancelled = false;
  int wholeCopies = 0;
  List<String>? lastExtensions;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const FilePickerAndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    lastExtensions = allowedExtensions;
    if (error != null) throw error!;
    if (isCancelled) return null;
    final doesCopy =
        androidOptions is! FilePickerAndroidOptions || androidOptions.safOptions.copyToCache;
    if (doesCopy) wholeCopies++;
    return AndroidPlatformFile(
      name: 'picked.bin',
      uri: Uri.parse(_address),
      bytesLength: sizeBytes,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _AndroidPicker android;
  late Directory cache;
  late ProviderContainer container;

  /// The calls Kotlin got, and what it answers.
  late List<List<Object?>> copyCalls;
  late Object? Function(int maxBytes) kotlin;

  setUp(() {
    android = _AndroidPicker();
    FilePickerPlatform.instance = android;
    cache = Directory.systemTemp.createTempSync('file_pickers_test');
    copyCalls = [];
    kotlin = (_) => [
      (File('${cache.path}/copy')..writeAsBytesSync([1, 2, 3])).path,
    ];
    messenger.setMockMessageHandler(_copyChannel, (message) async {
      const codec = pg.PickedFileHostApi.pigeonChannelCodec;
      final arguments = codec.decodeMessage(message)! as List<Object?>;
      copyCalls.add(arguments);
      return codec.encodeMessage(kotlin(arguments[1]! as int));
    });
    container = ProviderContainer();
  });
  tearDown(() {
    container.dispose();
    messenger.setMockMessageHandler(_copyChannel, null);
    cache.deleteSync(recursive: true);
  });

  const tuning = Tuning();
  final pickers =
      <
        ({
          String name,
          int maxBytes,

          /// Null when the user backs out or the file is too big for a backup.
          Future<List<int>?> Function() pickAndRead,
        })
      >[
        (
          name: 'Restore from backup',
          maxBytes: tuning.backup.maxFileBytes,
          pickAndRead: () async =>
              (await container
                      .read(backupFilePickerProvider)
                      .pick(maxBytes: tuning.backup.maxFileBytes))
                  ?.bytes,
        ),
        (
          name: 'Import saved tags',
          maxBytes: tuning.savedTagsImport.maxFileBytes,
          pickAndRead: () async =>
              await (await container.read(savedTagsFilePickerProvider).pick())?.readBytes(),
        ),
        (
          name: 'Import playlist',
          maxBytes: tuning.playlistImport.maxFileBytes,
          pickAndRead: () async =>
              await (await container.read(playlistFilePickerProvider).pick())?.readBytes(),
        ),
      ];

  for (final (:name, :maxBytes, :pickAndRead) in pickers) {
    group(name, () {
      /// A backup too big is no bytes, the others throw.
      Future<void> expectTooBig() async {
        if (name == 'Restore from backup') {
          expect(await pickAndRead(), isNull);
        } else {
          await expectLater(pickAndRead(), throwsA(isA<PickedFileTooBigException>()));
        }
      }

      test('reads the file and leaves no copy', () async {
        android.sizeBytes = 3;
        expect(await pickAndRead(), [1, 2, 3]);
        expect(android.wholeCopies, 0);
        expect(copyCalls, [
          [_address, maxBytes],
        ]);
        expect(cache.listSync(), isEmpty);
      });

      test('a file too big is refused before anything is copied', () async {
        android.sizeBytes = maxBytes + 1;
        await expectTooBig();
        expect(android.wholeCopies, 0);
        expect(copyCalls, isEmpty);
      });

      test('a file too big whose size Android does not know is refused too', () async {
        kotlin = (_) => [null];
        await expectTooBig();
        expect(android.wholeCopies, 0);
      });

      test('a file that cannot be read says so, with its name', () async {
        kotlin = (_) => ['picked-file-unreadable', 'No space left on device', null];
        await expectLater(
          pickAndRead(),
          throwsA(
            isA<PickedFileUnreadableException>().having((e) => e.fileName, 'name', 'picked.bin'),
          ),
        );
      });

      test('backing out, or a second tap while the picker opens, is nothing', () async {
        android.isCancelled = true;
        expect(await pickAndRead(), isNull);
        android.error = PlatformException(code: 'already_active');
        expect(await pickAndRead(), isNull);
        expect(copyCalls, isEmpty);
      });

      test('a picker that fails throws', () async {
        android.error = PlatformException(code: 'explorer_not_found');
        await expectLater(pickAndRead(), throwsA(isA<PlatformException>()));
      });
    });
  }

  test('only the playlist picker greys out other files', () async {
    await container.read(playlistFilePickerProvider).pick();
    expect(android.lastExtensions, ['m3u8', 'm3u']);
    await container.read(savedTagsFilePickerProvider).pick();
    expect(android.lastExtensions, isNull);
  });
}
