import 'key_value_settings.dart';

/// The music folders the user unticked in the folder checklist (kept per phone: folder paths
/// differ between phones). A folder not in this list, also one never seen before, counts as
/// ticked. Null until the list is first saved: then the user never chose (first start), or the
/// choice was saved by an older version as the ticked folders only.
class UntickedFoldersStore {
  UntickedFoldersStore(this._settings);

  final KeyValueSettings _settings;

  static const String untickedKey = 'musicFolders.unticked';

  Future<Set<String>?> read() async {
    final saved = await _settings.read(untickedKey);
    if (saved is! List) return null;
    return {
      for (final path in saved)
        if (path is String) path,
    };
  }

  Future<void> write(Set<String> folderPaths) =>
      _settings.write(untickedKey, folderPaths.toList()..sort(), orTakeBack: true);
}
