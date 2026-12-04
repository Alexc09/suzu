import 'package:flutter/foundation.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';

/// A style or language label: "Pop---K-pop" or "ja".
@immutable
class LabelKey {
  const LabelKey(this.kind, this.label);
  final LabelKind kind;
  final String label;

  /// "K-pop" or "Japanese".
  String get displayName => labelDisplayName(kind, label);

  /// The style's group ("Pop" for "Pop---K-pop"); null for languages and
  /// styles without a group.
  String? get styleGroup =>
      kind == LabelKind.style ? styleGroupName(label) : null;

  LabelField get field => switch (kind) {
    LabelKind.style => LabelField.style,
    LabelKind.language => LabelField.language,
  };

  @override
  bool operator ==(Object other) =>
      other is LabelKey && other.kind == kind && other.label == label;

  @override
  int get hashCode => Object.hash(kind, label);

  @override
  String toString() => 'LabelKey(${kind.name}, $label)';
}

/// Separator between group and style in the AI's style labels.
const String _styleGroupSeparator = '---';

/// "Pop" for "Pop---K-pop"; null when the label has no group.
String? styleGroupName(String styleLabel) {
  final at = styleLabel.indexOf(_styleGroupSeparator);
  return at <= 0 ? null : styleLabel.substring(0, at);
}

/// A label with its song count after the user's fixes.
@immutable
class LabelWithCount {
  const LabelWithCount(this.key, this.songCount);
  final LabelKey key;
  final int songCount;

  @override
  bool operator ==(Object other) =>
      other is LabelWithCount &&
      other.key == key &&
      other.songCount == songCount;

  @override
  int get hashCode => Object.hash(key, songCount);
}

/// A song the user took out of a label ("Not K-pop"), with the fix to undo.
@immutable
class RemovedSong {
  const RemovedSong({required this.songId, required this.fixId});
  final int songId;
  final int fixId;
}

/// Everything the Styles tab, the label picker and label pages show.
@immutable
class StylesState {
  const StylesState({
    required this.songCount,
    required this.analysedSongCount,
    required this.labels,
    required this.countByLabel,
    required this.pinned,
    required this.hiddenFixIdByLabel,
    required this.removedByLabel,
  });

  /// Present songs.
  final int songCount;

  /// Present songs with tags; 0 means analysis has not started.
  final int analysedSongCount;
  final LibraryLabels labels;

  /// Every label any song has, hidden ones included.
  final Map<LabelKey, int> countByLabel;

  /// In the user's order.
  final List<LabelKey> pinned;

  /// Labels hidden with "Hide this label", with the fix that hides them.
  final Map<LabelKey, int> hiddenFixIdByLabel;
  final Map<LabelKey, List<RemovedSong>> removedByLabel;

  bool get hasAnalysisStarted => analysedSongCount > 0;
  bool get isAnalysing => hasAnalysisStarted && analysedSongCount < songCount;

  bool isPinned(LabelKey key) => pinned.contains(key);
  bool isHidden(LabelKey key) => hiddenFixIdByLabel.containsKey(key);
  int countOf(LabelKey key) => countByLabel[key] ?? 0;

  /// Labels with songs of [kind], not hidden, most songs first, then name.
  List<LabelWithCount> visible(LabelKind kind) => sortByCount([
    for (final entry in countByLabel.entries)
      if (entry.key.kind == kind && !isHidden(entry.key))
        LabelWithCount(entry.key, entry.value),
  ]);

  /// Song ids under [key] after the user's fixes, by id.
  List<int> songIdsOf(LabelKey key) => switch (key.kind) {
    LabelKind.style => labels.songIdsWithStyle(key.label),
    LabelKind.language => labels.songIdsWithLanguage(key.label),
  };
}

/// Most songs first, then name (spec §6.7).
List<LabelWithCount> sortByCount(List<LabelWithCount> labels) =>
    labels..sort((a, b) {
      final byCount = b.songCount.compareTo(a.songCount);
      if (byCount != 0) return byCount;
      final byName = a.key.displayName.compareTo(b.key.displayName);
      return byName != 0 ? byName : a.key.label.compareTo(b.key.label);
    });

/// Counts every label in [labels], hidden ones included (the counts in
/// [LibraryLabels] leave hidden labels out, but the picker shows them).
Map<LabelKey, int> countAllLabels(LibraryLabels labels) {
  final counts = <LabelKey, int>{};
  for (final styles in labels.stylesBySongId.values) {
    for (final style in styles) {
      final key = LabelKey(LabelKind.style, style);
      counts[key] = (counts[key] ?? 0) + 1;
    }
  }
  for (final language in labels.languageBySongId.values) {
    final key = LabelKey(LabelKind.language, language);
    counts[key] = (counts[key] ?? 0) + 1;
  }
  return counts;
}
