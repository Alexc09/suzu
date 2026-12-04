import 'package:flutter/foundation.dart';

import 'key_value_settings.dart';

/// The Songs tab's sort choice as saved: the sort key's name (the Library's
/// `SongSortKey.name`) and its direction.
@immutable
class SavedSongSort {
  const SavedSongSort({required this.sortKeyName, required this.isDescending});
  final String sortKeyName;
  final bool isDescending;

  @override
  bool operator ==(Object other) =>
      other is SavedSongSort &&
      other.sortKeyName == sortKeyName &&
      other.isDescending == isDescending;

  @override
  int get hashCode => Object.hash(sortKeyName, isDescending);
}

/// Keeps the Songs tab's sort choice across restarts.
class LibrarySortStore {
  LibrarySortStore(this._settings);

  final KeyValueSettings _settings;

  static const String sortKeyKey = 'library.sortKey';
  static const String isDescendingKey = 'library.sortDescending';

  /// The saved choice, or null when none is saved or it is damaged.
  Future<SavedSongSort?> read() async {
    final sortKeyName = await _settings.read(sortKeyKey);
    final isDescending = await _settings.read(isDescendingKey);
    if (sortKeyName is! String || isDescending is! bool) return null;
    return SavedSongSort(sortKeyName: sortKeyName, isDescending: isDescending);
  }

  Future<void> save(SavedSongSort choice) => _settings.writeAll({
        sortKeyKey: choice.sortKeyName,
        isDescendingKey: choice.isDescending,
      });
}
