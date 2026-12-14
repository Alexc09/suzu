import '../core/theme/app_theme_choice.dart';
import 'models.dart';

/// Android screens and files outside the app: the app's settings page, the
/// export folder, the share sheet, and the screen Android shows while the app
/// starts.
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

  /// Android 13+ shows the start screen in [theme]'s page colour from the next
  /// time the app starts. Older Android follows the phone's light or dark look.
  Future<void> setStartScreenTheme(AppThemeChoice theme);
}
