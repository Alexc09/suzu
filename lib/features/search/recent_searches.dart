import 'package:flutter/foundation.dart';

import '../../data/settings/recent_searches_store.dart';

/// How many recent searches are kept (spec §6.6).
const int maxRecentSearches = 6;

/// The recent searches Search shows, and their copy on the phone. Changes show at once and are
/// saved behind them, also after the page has closed (an Undo can outlive it).
class RecentSearches {
  RecentSearches({required this._onChanged});

  final void Function(List<String> searches) _onChanged;

  late SavedRecentSearches _store;
  List<String> _searches = const [];

  /// Saves run one after another, so a later change never lands before an earlier one.
  Future<void> _lastSave = Future.value();

  /// True once the user changed the searches; the saved list then no longer replaces what the
  /// screen shows.
  bool _isChanged = false;

  /// Shows what [store] holds, from an empty list.
  void open(SavedRecentSearches store) {
    _searches = const [];
    useStore(store);
  }

  /// Reads and saves in [store] from now on. The searches shown stay until its own are read.
  void useStore(SavedRecentSearches store) {
    _store = store;
    _isChanged = false;
    _load();
  }

  Future<void> _load() async {
    await _lastSave; // Read the list only after earlier saves landed.
    final List<String> saved;
    try {
      saved = await _store.load();
    } on Object catch (error) {
      debugPrint('Could not load recent searches: $error');
      return; // Search works without them.
    }
    if (_isChanged) return;
    _searches = saved;
    _onChanged(saved);
  }

  /// Puts [query] first.
  void add(String query) {
    _show(addRecentSearch(_searches, query, maxCount: maxRecentSearches));
    _save((store) => store.add(query, maxCount: maxRecentSearches));
  }

  void remove(String query) => replaceAll([
    for (final search in _searches)
      if (search != query) search,
  ]);

  /// Clears every recent search and returns them for "Undo".
  List<String> clear() {
    final cleared = _searches;
    replaceAll(const []);
    return cleared;
  }

  void replaceAll(List<String> searches) {
    _show(searches);
    // The saved list is rebuilt oldest first, so it ends in the same order.
    _save((store) async {
      await store.clear();
      for (final query in searches.reversed) {
        await store.add(query, maxCount: maxRecentSearches);
      }
    });
  }

  void _show(List<String> searches) {
    _isChanged = true;
    _searches = searches;
    _onChanged(searches);
  }

  void _save(Future<void> Function(SavedRecentSearches store) change) {
    final store = _store;
    _lastSave = _lastSave
        .then((_) => change(store))
        .catchError((Object error) => debugPrint('Could not save recent searches: $error'));
  }
}
