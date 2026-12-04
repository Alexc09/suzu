import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'm3u8_builder.dart';

/// The platform part of Export: Android's folder picker (Storage Access Framework), writing the
/// files there, and Android's share sheet. The Kotlin side does not exist yet (see
/// [UnavailablePlaylistFileExporter]); the wiring agent overrides [playlistFileExporterProvider]
/// once the Pigeon calls land.
abstract interface class PlaylistFileExporter {
  /// Opens Android's folder picker, starting at [initial]. Null when the user cancels.
  Future<ExportFolder?> pickFolder({required ExportFolder initial});

  /// Writes each file into [folder] as UTF-8 text.
  Future<void> saveFiles(ExportFolder folder, List<PlaylistFile> files);

  /// Opens Android's share sheet with the files attached.
  Future<void> shareFiles(List<PlaylistFile> files);
}

/// Thrown while the platform calls are missing, so the sheet can say so instead of pretending.
class ExportUnavailableException implements Exception {
  const ExportUnavailableException(this.action);
  final String action;

  @override
  String toString() =>
      'ExportUnavailableException: $action needs the Android side, '
      'which is not built yet.';
}

/// Fails clearly until the Kotlin side exists (no quiet fallback).
class UnavailablePlaylistFileExporter implements PlaylistFileExporter {
  const UnavailablePlaylistFileExporter();

  @override
  Future<ExportFolder?> pickFolder({required ExportFolder initial}) =>
      Future.error(const ExportUnavailableException('pickFolder'));

  @override
  Future<void> saveFiles(ExportFolder folder, List<PlaylistFile> files) =>
      Future.error(const ExportUnavailableException('saveFiles'));

  @override
  Future<void> shareFiles(List<PlaylistFile> files) =>
      Future.error(const ExportUnavailableException('shareFiles'));
}

/// Records what would be saved or shared; for tests and screen work before the Kotlin side.
class FakePlaylistFileExporter implements PlaylistFileExporter {
  FakePlaylistFileExporter({this.pickedFolder, this.failure});

  /// What [pickFolder] returns (null = the user cancelled).
  ExportFolder? pickedFolder;

  /// When set, save and share throw it.
  Object? failure;

  final List<({ExportFolder folder, List<PlaylistFile> files})> saved = [];
  final List<List<PlaylistFile>> shared = [];

  @override
  Future<ExportFolder?> pickFolder({required ExportFolder initial}) async =>
      pickedFolder;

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
  (ref) => const UnavailablePlaylistFileExporter(),
);
