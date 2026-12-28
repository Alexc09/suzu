import 'dart:io';
import 'dart:typed_data';

import 'file_picker_service.dart';

/// [FilePickerService] for tests: the user picks the files of [picks], in order, then backs out.
class FakeFilePickerService implements FilePickerService {
  final List<FakePickedFile?> picks = [];

  @override
  Future<PickedFile?> pick({List<String>? extensions}) async =>
      picks.isEmpty ? null : picks.removeAt(0);
}

/// Copies go into [folder].
class FakePickedFile implements PickedFile {
  FakePickedFile({
    required this.name,
    required this.address,
    required this.bytes,
    required this.folder,
  });

  @override
  final String name;

  @override
  final String address;
  final Uint8List bytes;
  final Directory folder;

  @override
  Future<String> copy({required int maxBytes}) async {
    if (bytes.length > maxBytes) throw PickedFileTooBigException(name);
    return (File('${folder.createTempSync('picked-').path}/copy')..writeAsBytesSync(bytes)).path;
  }

  @override
  Future<Uint8List> read({required int maxBytes}) async {
    if (bytes.length > maxBytes) throw PickedFileTooBigException(name);
    return bytes;
  }
}
