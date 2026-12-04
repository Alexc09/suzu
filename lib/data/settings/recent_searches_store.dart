import 'key_value_settings.dart';

/// [query] added at the front; an older copy (case ignored) is dropped, and
/// the list keeps at most [maxCount]. Blank queries change nothing.
List<String> addRecentSearch(List<String> recent, String query,
    {required int maxCount}) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return recent;
  final lower = trimmed.toLowerCase();
  return [
    trimmed,
    ...recent.where((r) => r.toLowerCase() != lower),
  ].take(maxCount).toList();
}

/// "Recent searches" kept on the phone across restarts (spec §6.6): newest
/// first, no duplicates (case ignored).
class SavedRecentSearches {
  SavedRecentSearches(this._settings);

  final KeyValueSettings _settings;

  static const String recentSearchesKey = 'search.recent';

  Future<List<String>> load() async =>
      stringListOf(await _settings.read(recentSearchesKey));

  /// Saves [query] at the front and returns the new list (at most
  /// [maxCount] searches).
  Future<List<String>> add(String query, {required int maxCount}) async {
    final recent =
        addRecentSearch(await load(), query, maxCount: maxCount);
    await _settings.write(recentSearchesKey, recent);
    return recent;
  }

  Future<void> clear() => _settings.write(recentSearchesKey, null);
}
