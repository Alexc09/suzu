import 'key_value_settings.dart';

/// Which Home rows the user hid or collapsed (row keys come from Home, for
/// example `more-like` and `mix-3`). Kept across restarts.
class HomeRowsStore {
  HomeRowsStore(this._settings);

  final KeyValueSettings _settings;

  static const String hiddenRowsKey = 'home.hiddenRows';
  static const String collapsedRowsKey = 'home.collapsedRows';

  Future<Set<String>> hiddenRows() => _rows(hiddenRowsKey);

  Future<Set<String>> collapsedRows() => _rows(collapsedRowsKey);

  Future<void> setHidden(String rowKey, {required bool isHidden}) =>
      _set(hiddenRowsKey, rowKey, isIn: isHidden);

  Future<void> setCollapsed(String rowKey, {required bool isCollapsed}) =>
      _set(collapsedRowsKey, rowKey, isIn: isCollapsed);

  Future<Set<String>> _rows(String key) async =>
      stringListOf(await _settings.read(key)).toSet();

  Future<void> _set(String key, String rowKey, {required bool isIn}) async {
    final rows = await _rows(key);
    isIn ? rows.add(rowKey) : rows.remove(rowKey);
    await _settings.write(key, (rows.toList()..sort()));
  }
}
