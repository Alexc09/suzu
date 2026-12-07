import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings/home_rows_store.dart';
import '../../data/settings/settings_providers.dart';

/// Which Home AI rows the user collapsed, saved in [HomeRowsStore], and whether "More like what
/// you played" is hidden, which lasts until the app restarts. Hidden sound mixes are in
/// `hiddenMixesProvider`.
@immutable
class HomeRowsVisibility {
  const HomeRowsVisibility({this.collapsedRows = const {}, this.isMoreLikeHidden = false});

  final Set<String> collapsedRows;
  final bool isMoreLikeHidden;

  HomeRowsVisibility copyWith({Set<String>? collapsedRows, bool? isMoreLikeHidden}) =>
      HomeRowsVisibility(
        collapsedRows: collapsedRows ?? this.collapsedRows,
        isMoreLikeHidden: isMoreLikeHidden ?? this.isMoreLikeHidden,
      );

  @override
  bool operator ==(Object other) =>
      other is HomeRowsVisibility &&
      const SetEquality<String>().equals(other.collapsedRows, collapsedRows) &&
      other.isMoreLikeHidden == isMoreLikeHidden;

  @override
  int get hashCode =>
      Object.hash(const SetEquality<String>().hash(collapsedRows), isMoreLikeHidden);
}

/// Row keys: Row 1 and one per sound mix.
abstract final class HomeRowKeys {
  static const String moreLike = 'more-like';
  static String mix(int mixIndex) => 'mix-$mixIndex';
}

/// Shows every row open at first, then the saved choices once [HomeRowsStore] has read them.
class HomeRowsVisibilityNotifier extends Notifier<HomeRowsVisibility> {
  late HomeRowsStore _store;

  @override
  HomeRowsVisibility build() {
    _store = ref.watch(homeRowsStoreProvider);
    _restoreSaved();
    return const HomeRowsVisibility();
  }

  Future<void> _restoreSaved() async {
    final collapsed = await _store.collapsedRows();
    if (!ref.mounted) return;
    state = state.copyWith(collapsedRows: collapsed);
  }

  Future<void> toggleCollapsed(String rowKey) {
    final collapsed = {...state.collapsedRows};
    final isCollapsed = !collapsed.remove(rowKey);
    if (isCollapsed) collapsed.add(rowKey);
    state = state.copyWith(collapsedRows: collapsed);
    return _store.setCollapsed(rowKey, isCollapsed: isCollapsed);
  }

  void setMoreLikeHidden({required bool isHidden}) =>
      state = state.copyWith(isMoreLikeHidden: isHidden);
}

final homeRowsVisibilityProvider = NotifierProvider<HomeRowsVisibilityNotifier, HomeRowsVisibility>(
  HomeRowsVisibilityNotifier.new,
);
