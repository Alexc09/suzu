import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which Home AI rows the user collapsed or hid, and the analysis chip's state. Kept in memory
/// for now: the settings store that would save it is not built yet.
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

class HomeRowsVisibilityNotifier extends Notifier<HomeRowsVisibility> {
  @override
  HomeRowsVisibility build() => const HomeRowsVisibility();

  void toggleCollapsed(String rowKey) {
    final collapsed = {...state.collapsedRows};
    if (!collapsed.remove(rowKey)) collapsed.add(rowKey);
    state = state.copyWith(collapsedRows: collapsed);
  }

  void setHidden(String rowKey, {required bool isHidden}) {
    final hidden = {...state.hiddenRows};
    isHidden ? hidden.add(rowKey) : hidden.remove(rowKey);
    state = state.copyWith(hiddenRows: hidden);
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
