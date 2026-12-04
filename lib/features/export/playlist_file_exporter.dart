import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/models.dart' as platform;
import '../../platform/providers.dart';
import '../../platform/system_service.dart';
import 'm3u8_builder.dart';

/// The platform part of Export: Android's folder picker (Storage Access Framework), writing the
/// files there, and Android's share sheet. Save and share throw
/// [platform.FileExportException] when they fail.
abstract interface class PlaylistFileExporter {
  /// Opens Android's folder picker, starting at [initial]. Null when the user cancels.
  Future<ExportFolder?> pickFolder({required ExportFolder initial});

  /// Writes each file into [folder] as UTF-8 text. [folder] must come from [pickFolder] (it
  /// needs the access Android gave for it).
  Future<void> saveFiles(ExportFolder folder, List<PlaylistFile> files);

  /// Opens Android's share sheet with the files attached.
  Future<void> shareFiles(List<PlaylistFile> files);
}

/// Android's mount point for the phone's main storage volume (`primary`).
const String _primaryVolumeId = 'primary';

/// Other volumes (an SD card) are mounted under this folder by their id.
const String _storageMountFolder = '/storage';

/// The real exporter, over the app's [SystemService].
class SystemPlaylistFileExporter implements PlaylistFileExporter {
  SystemPlaylistFileExporter(this._system);

  final SystemService _system;

  @override
  Future<ExportFolder?> pickFolder({required ExportFolder initial}) async {
    final picked = await _system.pickExportFolder(
      initialRelativePath: initial.relativePath,
    );
    return picked == null ? null : exportFolderOf(picked);
  }

  @override
  Future<void> saveFiles(ExportFolder folder, List<PlaylistFile> files) async {
    final treeUri = folder.platformUri;
    if (treeUri == null) {
      throw ArgumentError.value(folder, 'folder', 'was not picked yet');
    }
    await _system.saveTextFiles(treeUri, _textFiles(files));
  }

  @override
  Future<void> shareFiles(List<PlaylistFile> files) =>
      _system.shareTextFiles(_textFiles(files));

  List<platform.TextFile> _textFiles(List<PlaylistFile> files) => [
    for (final file in files)
      platform.TextFile(fileName: file.fileName, utf8Text: file.text),
  ];
}

/// The picked folder as Export uses it: the volume becomes its path (`primary` is
/// `/storage/emulated/0`), and the sheet shows the path from the volume ("Music/Exports"), or
/// the system's name for places without a path (a cloud drive).
ExportFolder exportFolderOf(platform.ExportFolder picked) {
  final volume = picked.storageRoot;
  final relativePath = picked.relativePath;
  return ExportFolder(
    label: relativePath == null || relativePath.isEmpty
        ? picked.label
        : relativePath,
    storageRoot: switch (volume) {
      null => null,
      _primaryVolumeId => primaryStorageRoot,
      _ => '$_storageMountFolder/$volume',
    },
    relativePath: relativePath,
    platformUri: picked.treeUri,
  );
}

/// Records what would be saved or shared; for tests.
class FakePlaylistFileExporter implements PlaylistFileExporter {
  FakePlaylistFileExporter({this.pickedFolder, this.failure});

  /// What [pickFolder] returns (null = the user cancelled).
  ExportFolder? pickedFolder;

  /// When set, save and share throw it.
  Object? failure;

  final List<ExportFolder> pickRequests = [];
  final List<({ExportFolder folder, List<PlaylistFile> files})> saved = [];
  final List<List<PlaylistFile>> shared = [];

  @override
  Future<ExportFolder?> pickFolder({required ExportFolder initial}) async {
    pickRequests.add(initial);
    return pickedFolder;
  }

  @override
  Future<void> saveFiles(ExportFolder folder, List<PlaylistFile> files) async {
    final error = failure;
    if (error != null) throw error;
    saved.add((folder: folder, files: List.unmodifiable(files)));
  }

  @override
  Future<void> shareFiles(List<PlaylistFile> files) async {
    final error = failure;
    if (error != null) throw error;
    shared.add(List.unmodifiable(files));
  }
}

final playlistFileExporterProvider = Provider<PlaylistFileExporter>(
  (ref) => SystemPlaylistFileExporter(ref.watch(systemServiceProvider)),
);
