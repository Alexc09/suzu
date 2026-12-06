import 'models.dart';

/// Android screens and files outside the app: the app's settings page, the
/// export folder, and the share sheet.
abstract interface class SystemService {
  /// Opens this app's page in the system Settings app (for example to turn a
  /// denied permission back on).
  Future<void> openAppSettings();

  /// Shows the system folder picker, starting at [initialRelativePath] on
  /// phone storage when given (e.g. `Music/Exports`). Returns null when the
  /// user cancels. Throws [StateError] if the picker is already showing.
  Future<ExportFolder?> pickExportFolder({String? initialRelativePath});

  /// Writes [files] into the folder at [treeUri] (from [pickExportFolder]),
  /// replacing files of the same name. Throws [FileExportException].
  Future<SaveTextFilesResult> saveTextFiles(
    String treeUri,
    List<TextFile> files,
  );

  /// Opens the system share sheet with [files] attached. Throws
  /// [FileExportException], also when [files] is empty.
  Future<void> shareTextFiles(List<TextFile> files);

  /// The wallpaper's accent colour as an ARGB number (Android 12 and later), or null when the
  /// phone does not offer one.
  Future<int?> wallpaperAccentColor();
}
