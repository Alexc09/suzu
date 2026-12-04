import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings/home_rows_store.dart';
import '../../data/settings/settings_providers.dart';

/// Which Home AI rows the user collapsed or hid, and the analysis chip's state. Hidden and
/// collapsed rows are saved in [HomeRowsStore]; the analysis chip's state lasts until the app
/// closes.
@immutable
class HomeRowsVisibility {
  const HomeRowsVisibility({
    this.collapsedRows = const {},
    this.hiddenRows = const {},
    this.isAnalysisChipHidden = false,
    this.isAnalysisChipExpanded = false,
  });

  final Set<String> collapsedRows;
  final Set<String> hiddenRows;
  final bool isAnalysisChipHidden;
  final bool isAnalysisChipExpanded;

  HomeRowsVisibility copyWith({
    Set<String>? collapsedRows,
    Set<String>? hiddenRows,
    bool? isAnalysisChipHidden,
    bool? isAnalysisChipExpanded,
  }) => HomeRowsVisibility(
    collapsedRows: collapsedRows ?? this.collapsedRows,
    hiddenRows: hiddenRows ?? this.hiddenRows,
    isAnalysisChipHidden: isAnalysisChipHidden ?? this.isAnalysisChipHidden,
    isAnalysisChipExpanded:
        isAnalysisChipExpanded ?? this.isAnalysisChipExpanded,
  );

  @override
  bool operator ==(Object other) =>
      other is HomeRowsVisibility &&
      const SetEquality<String>().equals(other.collapsedRows, collapsedRows) &&
      const SetEquality<String>().equals(other.hiddenRows, hiddenRows) &&
      other.isAnalysisChipHidden == isAnalysisChipHidden &&
      other.isAnalysisChipExpanded == isAnalysisChipExpanded;

  @override
  int get hashCode => Object.hash(
    const SetEquality<String>().hash(collapsedRows),
    const SetEquality<String>().hash(hiddenRows),
    isAnalysisChipHidden,
    isAnalysisChipExpanded,
  );
}

/// Row keys: Row 1 and one per sound mix.
abstract final class HomeRowKeys {
  static const String moreLike = 'more-like';
  static String mix(int mixIndex) => 'mix-$mixIndex';
}

/// Shows every row at first, then the saved choices once [HomeRowsStore] has read them.
class HomeRowsVisibilityNotifier extends Notifier<HomeRowsVisibility> {
  late HomeRowsStore _store;

  @override
  HomeRowsVisibility build() {
    _store = ref.watch(homeRowsStoreProvider);
    _restoreSaved();
    return const HomeRowsVisibility();
  }

  Future<void> _restoreSaved() async {
    final hidden = await _store.hiddenRows();
    final collapsed = await _store.collapsedRows();
    if (!ref.mounted) return;
    state = state.copyWith(hiddenRows: hidden, collapsedRows: collapsed);
  }

  Future<void> toggleCollapsed(String rowKey) {
    final collapsed = {...state.collapsedRows};
    final isCollapsed = !collapsed.remove(rowKey);
    if (isCollapsed) collapsed.add(rowKey);
    state = state.copyWith(collapsedRows: collapsed);
    return _store.setCollapsed(rowKey, isCollapsed: isCollapsed);
  }

  Future<void> setHidden(String rowKey, {required bool isHidden}) {
    final hidden = {...state.hiddenRows};
    isHidden ? hidden.add(rowKey) : hidden.remove(rowKey);
    state = state.copyWith(hiddenRows: hidden);
    return _store.setHidden(rowKey, isHidden: isHidden);
  }

  void setAnalysisChipHidden(bool isHidden) =>
      state = state.copyWith(isAnalysisChipHidden: isHidden);

  void toggleAnalysisChipExpanded() => state = state.copyWith(
    isAnalysisChipExpanded: !state.isAnalysisChipExpanded,
  );
}

final homeRowsVisibilityProvider =
    NotifierProvider<HomeRowsVisibilityNotifier, HomeRowsVisibility>(
      HomeRowsVisibilityNotifier.new,
    );
