import 'dart:io';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import 'bridge/bridge.g.dart' as pg;
import 'file_picker_service.dart';

/// [FilePickerService] with the file_picker package. It gives only the file's address: by default it
/// copies the whole file into the app's cache before the app knows its size. The Kotlin
/// PickedFileBridge copies what may be read.
class AndroidFilePickerService implements FilePickerService {
  AndroidFilePickerService({pg.PickedFileHostApi? hostApi})
    : _hostApi = hostApi ?? pg.PickedFileHostApi();

  /// The package's error code when its picker is already on the screen.
  static const String _alreadyOpenCode = 'already_active';

  final pg.PickedFileHostApi _hostApi;

  @override
  Future<PickedFile?> pick({List<String>? extensions}) async {
    try {
      final file = await FilePicker.pickFile(
        type: extensions == null ? FileType.any : FileType.custom,
        allowedExtensions: extensions,
        androidOptions: const FilePickerAndroidOptions(
          safOptions: AndroidSAFOptions(copyToCache: false),
        ),
      );
      return file == null ? null : _AndroidPickedFile(_hostApi, file);
    } on PlatformException catch (error) {
      // A second tap before the picker showed: the first one gets the file.
      if (error.code == _alreadyOpenCode) return null;
      rethrow;
    }
  }
}

class _AndroidPickedFile implements PickedFile {
  _AndroidPickedFile(this._hostApi, this._file);

  final pg.PickedFileHostApi _hostApi;
  final PlatformFile _file;

  @override
  String get name => _file.name;

  @override
  String get address => _file.uri.toString();

  @override
  Future<String> copy({required int maxBytes}) async {
    final sizeBytes = _file.lengthSync();
    if (sizeBytes != null && sizeBytes > maxBytes) throw PickedFileTooBigException(name);
    try {
      final copyPath = await _hostApi.copyPickedFile(address, maxBytes);
      if (copyPath == null) throw PickedFileTooBigException(name);
      return copyPath;
    } on PlatformException catch (error) {
      throw PickedFileUnreadableException(name, error);
    }
  }

  @override
  Future<Uint8List> read({required int maxBytes}) async {
    final copied = File(await copy(maxBytes: maxBytes));
    try {
      try {
        return await copied.readAsBytes();
      } finally {
        await copied.delete();
      }
    } on FileSystemException catch (error) {
      throw PickedFileUnreadableException(name, error);
    }
  }
}
