import 'settings_store.dart';

/// Keys of settings the app no longer has: Now playing style and Colour source (design
/// 2026-12-07). They are dropped when the file is read and when an old backup is restored, so the
/// next write leaves none behind.
const Set<String> retiredSettingsKeys = {'nowPlaying.style', 'colourSource'};

/// Typed keys on top of one [SettingsStore]. The store is read once, on the
/// first use; every change writes the whole map, one write at a time, and
/// keeps keys it does not know (so several stores can share one file).
class KeyValueSettings {
  KeyValueSettings(this._store);

  final SettingsStore _store;
  Future<Map<String, Object?>>? _values;
  Future<void> _lastWrite = Future.value();

  Future<Map<String, Object?>> _loaded() =>
      _values ??= _store.read().then(_withoutRetired);

  static Map<String, Object?> _withoutRetired(Map<String, Object?> values) => {
    for (final MapEntry(:key, :value) in values.entries)
      if (!retiredSettingsKeys.contains(key)) key: value,
  };

  Future<Object?> read(String key) async => (await _loaded())[key];

  /// A copy of every saved key (for a backup).
  Future<Map<String, Object?>> readAll() async => {...await _loaded()};

  /// Makes the saved keys exactly [values] (a restore), in one write.
  Future<void> replaceAll(Map<String, Object?> values) async {
    final current = await _loaded();
    await writeAll({
      for (final key in current.keys)
        if (!values.containsKey(key)) key: null,
      ..._withoutRetired(values),
    });
  }

  /// Saves [value] under [key]; null removes the key.
  Future<void> write(String key, Object? value) => writeAll({key: value});

  /// Saves several keys in one write; a null value removes its key. Keys not
  /// in [entries] stay as they are.
  Future<void> writeAll(Map<String, Object?> entries) async {
    final values = await _loaded();
    for (final MapEntry(:key, :value) in entries.entries) {
      value == null ? values.remove(key) : values[key] = value;
    }
    final snapshot = {...values};
    final previous = _lastWrite;
    final write = () async {
      try {
        await previous;
      } on Object {
        // That write's own caller got its error; this newer snapshot still
        // has to be saved.
      }
      await _store.write(snapshot);
    }();
    _lastWrite = write;
    return write;
  }
}

/// The strings in [value] when it is a list; anything else (a damaged or
/// old file) reads as empty. Non-string items are skipped.
List<String> stringListOf(Object? value) =>
    value is List ? [for (final item in value) if (item is String) item] : [];
