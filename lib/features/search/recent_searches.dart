import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Recent searches" (spec §4.9, §6.6): saved when the user presses Enter or taps a result.

/// How many recent searches are kept.
const int maxRecentSearches = 6;

/// [query] added at the front; an older copy (case ignored) is dropped, and the list keeps at
/// most [maxRecentSearches]. Blank queries change nothing.
List<String> addRecentSearch(List<String> recent, String query) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return recent;
  final lower = trimmed.toLowerCase();
  return [
    trimmed,
    ...recent.where((r) => r.toLowerCase() != lower),
  ].take(maxRecentSearches).toList();
}

/// Where recent searches live. The real store should keep them on the phone across restarts
/// (the screen says "They stay on this phone"); there is no settings store in lib/data yet, so
/// the default keeps them in memory for the app's lifetime. Listed in the milestone-1 report.
abstract interface class RecentSearchesStore {
  List<String> load();
  void save(List<String> recent);
}

class InMemoryRecentSearchesStore implements RecentSearchesStore {
  List<String> _recent = const [];

  @override
  List<String> load() => _recent;

  @override
  void save(List<String> recent) => _recent = List.unmodifiable(recent);
}

/// App-wide, so recent searches survive leaving the Search tab.
final recentSearchesStoreProvider = Provider<RecentSearchesStore>(
  (ref) => InMemoryRecentSearchesStore(),
);
