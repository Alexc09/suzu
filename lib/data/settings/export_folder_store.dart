import 'package:flutter/foundation.dart';

import 'key_value_settings.dart';

/// The folder Export last saved into, as picked in Android's folder picker.
@immutable
class SavedExportFolder {
  const SavedExportFolder({
    required this.label,
    required this.treeUri,
    this.storageRoot,
    this.relativePath,
  });

  /// What the Export sheet shows after "Save to", e.g. `Music/Playlists`.
  final String label;

  /// The Storage Access Framework tree URI the app kept access to.
  final String treeUri;
  final String? storageRoot;
  final String? relativePath;

  @override
  bool operator ==(Object other) =>
      other is SavedExportFolder &&
      other.label == label &&
      other.treeUri == treeUri &&
      other.storageRoot == storageRoot &&
      other.relativePath == relativePath;

  @override
  int get hashCode => Object.hash(label, treeUri, storageRoot, relativePath);
}

/// Keeps the last Export folder, so the next export saves there without the picker
/// (review R1-D03). The folder access works only on this phone, so a backup must not hold
/// [folderKey].
class ExportFolderStore {
  ExportFolderStore(this._settings);

  final KeyValueSettings _settings;

  static const String folderKey = 'export.folder';

  static const String _label = 'label';
  static const String _treeUri = 'treeUri';
  static const String _storageRoot = 'storageRoot';
  static const String _relativePath = 'relativePath';

  /// The saved folder, or null when none is saved or it is damaged.
  Future<SavedExportFolder?> read() async {
    final value = await _settings.read(folderKey);
    if (value is! Map) return null;
    final label = value[_label];
    final treeUri = value[_treeUri];
    if (label is! String || treeUri is! String) return null;
    final storageRoot = value[_storageRoot];
    final relativePath = value[_relativePath];
    return SavedExportFolder(
      label: label,
      treeUri: treeUri,
      storageRoot: storageRoot is String ? storageRoot : null,
      relativePath: relativePath is String ? relativePath : null,
    );
  }

  Future<void> save(SavedExportFolder folder) => _settings.write(folderKey, {
    _label: folder.label,
    _treeUri: folder.treeUri,
    _storageRoot: ?folder.storageRoot,
    _relativePath: ?folder.relativePath,
  });

  Future<void> forget() => _settings.write(folderKey, null);
}
