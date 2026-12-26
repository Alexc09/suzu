import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/save_quietly.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_providers.dart';

import 'styles_state.dart';

/// The order of "More styles" on the Styles tab (design tonal-styles.js `SORTS`).
enum StylesSort {
  /// Biggest styles first (the default).
  mostSongs,

  /// Smallest styles first.
  fewestSongs,

  /// By name.
  aToZ,

  /// Grouped by style family (Pop, Classical…), the only order with group headings.
  byFamily,
}

/// Sorts [styles] by [sort]. [nameOf] gives the shown name, for A to Z and for ties. Families
/// come in the order of their biggest style, biggest style first inside each.
List<LabelWithCount> sortStyles(
  List<LabelWithCount> styles,
  StylesSort sort,
  String Function(LabelWithCount style) nameOf,
) {
  int byName(LabelWithCount a, LabelWithCount b) =>
      nameOf(a).toLowerCase().compareTo(nameOf(b).toLowerCase());
  int biggestFirst(LabelWithCount a, LabelWithCount b) {
    final byCount = b.songCount.compareTo(a.songCount);
    return byCount != 0 ? byCount : byName(a, b);
  }

  final sorted = [...styles];
  switch (sort) {
    case StylesSort.mostSongs:
      sorted.sort(biggestFirst);
    case StylesSort.fewestSongs:
      sorted.sort((a, b) {
        final byCount = a.songCount.compareTo(b.songCount);
        return byCount != 0 ? byCount : byName(a, b);
      });
    case StylesSort.aToZ:
      sorted.sort(byName);
    case StylesSort.byFamily:
      sorted.sort(biggestFirst);
      final familyRank = <String, int>{};
      for (final style in sorted) {
        familyRank.putIfAbsent(style.key.styleGroup ?? '', () => familyRank.length);
      }
      sorted.sort((a, b) {
        final byFamily = familyRank[a.key.styleGroup ?? '']!.compareTo(
          familyRank[b.key.styleGroup ?? '']!,
        );
        return byFamily != 0 ? byFamily : biggestFirst(a, b);
      });
  }
  return sorted;
}

/// Keeps the "More styles" order across restarts (and in backups, which copy every setting).
class StylesSortStore {
  StylesSortStore(this._settings);

  final KeyValueSettings _settings;

  static const String sortKey = 'styles.moreStylesSort';

  /// The saved order, or Most songs when none is saved or it is unknown.
  Future<StylesSort> read() async {
    final saved = await _settings.read(sortKey);
    return StylesSort.values.firstWhere(
      (sort) => sort.name == saved,
      orElse: () => StylesSort.mostSongs,
    );
  }

  Future<void> save(StylesSort sort) => _settings.write(sortKey, sort.name);
}

final stylesSortStoreProvider = Provider<StylesSortStore>(
  (ref) => StylesSortStore(ref.watch(keyValueSettingsProvider)),
);

/// The "More styles" order: Most songs until the saved choice loads.
class StylesSortNotifier extends Notifier<StylesSort> {
  bool _isPicked = false;

  @override
  StylesSort build() {
    _isPicked = false;
    // Watched: a restore replaces the settings, and the store with them.
    ref.watch(stylesSortStoreProvider).read().then((saved) {
      if (!_isPicked && ref.mounted) state = saved;
    });
    return StylesSort.mostSongs;
  }

  Future<void> pick(StylesSort sort) {
    _isPicked = true;
    state = sort;
    final store = ref.read(stylesSortStoreProvider);
    return saveQuietly('the order of the styles', () => store.save(sort));
  }
}

final stylesSortProvider = NotifierProvider<StylesSortNotifier, StylesSort>(StylesSortNotifier.new);
