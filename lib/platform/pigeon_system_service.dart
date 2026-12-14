import 'package:flutter/services.dart';

import '../core/theme/app_theme_choice.dart';
import 'bridge/bridge.g.dart' as pg;
import 'bridge/bridge_converters.dart';
import 'models.dart';
import 'system_service.dart';

/// [SystemService] backed by the Kotlin SystemBridge.
class PigeonSystemService implements SystemService {
  PigeonSystemService({pg.SystemHostApi? hostApi})
    : _hostApi = hostApi ?? pg.SystemHostApi();

  /// The error code Kotlin sends when the folder picker is already showing.
  static const String pickerBusyCode = 'picker-busy';

  final pg.SystemHostApi _hostApi;

  @override
  Future<void> openAppSettings() => _hostApi.openAppSettings();

  @override
  Future<ExportFolder?> pickExportFolder({String? initialRelativePath}) async {
    try {
      final folder = await _hostApi.pickExportFolder(initialRelativePath);
      return folder == null ? null : exportFolderFromBridge(folder);
    } on PlatformException catch (error) {
      if (error.code == pickerBusyCode) {
        throw StateError('The folder picker is already showing');
      }
      rethrow;
    }
  }

  @override
  Future<SaveTextFilesResult> saveTextFiles(
    String treeUri,
    List<TextFile> files,
  ) => _asExportErrors(() async {
    final result = await _hostApi.saveTextFiles(
      treeUri,
      files.map(textFileToBridge).toList(),
    );
    return SaveTextFilesResult(
      savedFileNames: List.unmodifiable(result.savedFileNames),
    );
  });

  @override
  Future<void> shareTextFiles(List<TextFile> files) => _asExportErrors(
    () => _hostApi.shareTextFiles(files.map(textFileToBridge).toList()),
  );

  @override
  Future<void> setStartScreenTheme(AppThemeChoice theme) =>
      _hostApi.setStartScreenTheme(theme.name);

  Future<T> _asExportErrors<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      final failure = FileExportFailure.fromPlatformCode(error.code);
      if (failure == null) rethrow;
      final details = error.details;
      throw FileExportException(
        failure,
        error.message ?? failure.name,
        savedFileNames: details is List
            ? List.unmodifiable(details.whereType<String>())
            : const [],
      );
    }
  }
}
