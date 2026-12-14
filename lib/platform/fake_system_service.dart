import '../core/theme/app_theme_choice.dart';
import 'models.dart';
import 'system_service.dart';

/// In-memory [SystemService] for widget tests and screen work. Records every
/// call; the folder the "user" picks and any failure are set by the test.
///
/// Unlike the real one it does not replace characters Android rejects in file
/// names: saved names are returned exactly as given.
class FakeSystemService implements SystemService {
  FakeSystemService({this.folderToPick});

  /// What the "user" picks; null means they cancel.
  ExportFolder? folderToPick;

  /// When set, the next save or share throws it (and then clears it).
  FileExportException? nextExportFailure;

  int appSettingsOpenCount = 0;

  /// The initialRelativePath of each [pickExportFolder] call, in order.
  final List<String?> pickRequests = [];

  /// Files written so far, by tree URI then file name. A later save of the
  /// same name replaces the text, like the real one.
  final Map<String, Map<String, String>> savedFilesByFolder = {};

  /// The files of each [shareTextFiles] call, in order.
  final List<List<TextFile>> shares = [];

  /// The theme of each [setStartScreenTheme] call, in order.
  final List<AppThemeChoice> startScreenThemes = [];

  @override
  Future<void> openAppSettings() async => appSettingsOpenCount++;

  @override
  Future<void> setStartScreenTheme(AppThemeChoice theme) async =>
      startScreenThemes.add(theme);

  @override
  Future<ExportFolder?> pickExportFolder({String? initialRelativePath}) async {
    pickRequests.add(initialRelativePath);
    return folderToPick;
  }

  @override
  Future<SaveTextFilesResult> saveTextFiles(
    String treeUri,
    List<TextFile> files,
  ) async {
    _throwPendingFailure();
    _checkFileNames(files);
    final folder = savedFilesByFolder.putIfAbsent(treeUri, () => {});
    for (final file in files) {
      folder[file.fileName] = file.utf8Text;
    }
    return SaveTextFilesResult(
      savedFileNames: List.unmodifiable(files.map((file) => file.fileName)),
    );
  }

  @override
  Future<void> shareTextFiles(List<TextFile> files) async {
    _throwPendingFailure();
    if (files.isEmpty) {
      throw const FileExportException(
        FileExportFailure.invalidFileName,
        'There are no files to share',
      );
    }
    _checkFileNames(files);
    shares.add(List.unmodifiable(files));
  }

  void _throwPendingFailure() {
    final failure = nextExportFailure;
    if (failure == null) return;
    nextExportFailure = null;
    throw failure;
  }

  /// The same names the real service rejects before writing anything.
  void _checkFileNames(List<TextFile> files) {
    final names = <String>{};
    for (final file in files) {
      final name = file.fileName.trim();
      final hasNothingUsable =
          name.isEmpty || name.split('').every((c) => c == '.');
      if (hasNothingUsable || !names.add(name)) {
        throw FileExportException(
          FileExportFailure.invalidFileName,
          '"${file.fileName}" is not a usable file name',
        );
      }
    }
  }
}
