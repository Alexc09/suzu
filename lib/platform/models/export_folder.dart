import 'package:flutter/foundation.dart';

/// A folder the user picked for exports. The app keeps read and write access
/// to it across restarts.
@immutable
class ExportFolder {
  const ExportFolder({
    required this.treeUri,
    this.storageRoot,
    this.relativePath,
    required this.label,
  });

  /// The Storage Access Framework tree URI, e.g.
  /// `content://com.android.externalstorage.documents/tree/primary%3AMusic%2FExports`.
  final String treeUri;

  /// The storage volume, e.g. `primary` for phone storage; null for folders
  /// that are not on phone storage or an SD card (a cloud drive, Downloads).
  final String? storageRoot;

  /// Path from the storage root without slashes at either end, e.g.
  /// `Music/Exports` (empty for the root itself); null like [storageRoot].
  final String? relativePath;

  /// The folder's name as the system shows it, e.g. `Exports`.
  final String label;

  @override
  bool operator ==(Object other) =>
      other is ExportFolder &&
      other.treeUri == treeUri &&
      other.storageRoot == storageRoot &&
      other.relativePath == relativePath &&
      other.label == label;

  @override
  int get hashCode => Object.hash(treeUri, storageRoot, relativePath, label);

  @override
  String toString() => 'ExportFolder($label, $storageRoot:$relativePath)';
}
