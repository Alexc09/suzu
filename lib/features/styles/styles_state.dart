import 'package:flutter/foundation.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';

/// A label: a style ("Pop---K-pop"), a language ("ja"), or a Sound or
/// Instrument tag ("party", "piano"). Its on-screen name comes from
/// `labelName` (label_row.dart), because Sound and Instrument names are
/// translated.
@immutable
class LabelKey {
  const LabelKey(this.kind, this.label);
  final LabelKind kind;
  final String label;

  /// The style's group ("Pop" for "Pop---K-pop"); null for other kinds and
  /// styles without a group.
  String? get styleGroup =>
      kind == LabelKind.style ? styleGroupName(label) : null;

  /// Sound or Instrument; null for styles and languages.
  TagFamily? get family => tagFamilyOf(kind);

  SoundTag? get soundTag =>
      kind == LabelKind.sound ? SoundTag.values.asNameMap()[label] : null;

  InstrumentTag? get instrumentTag => kind == LabelKind.instrument
      ? InstrumentTag.values.asNameMap()[label]
      : null;

  /// The fix field of a style or language label; null for Sound and
  /// Instrument labels, whose fixes are `TagFamilyFix`es.
  LabelField? get field => switch (kind) {
    LabelKind.style => LabelField.style,
    LabelKind.language => LabelField.language,
    LabelKind.sound || LabelKind.instrument => null,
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
/// [family] says the fix is a Sound or Instrument fix (`tag_family_fixes`);
/// null for a style or language fix.
@immutable
class RemovedSong {
  const RemovedSong({required this.songId, required this.fixId, this.family});
  final int songId;
  final int fixId;
  final TagFamily? family;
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
    LabelKind.sound => switch (key.soundTag) {
      final tag? => labels.songIdsWithSound(tag),
      null => const [],
    },
    LabelKind.instrument => switch (key.instrumentTag) {
      final tag? => labels.songIdsWithInstrument(tag),
      null => const [],
    },
  };

  /// Whether the song with [songId] shows [key] after the user's fixes.
  bool songHasLabel(int songId, LabelKey key) =>
      switch (key.kind) {
        LabelKind.style => labels.stylesBySongId[songId]?.contains(key.label),
        LabelKind.language => labels.languageBySongId[songId] == key.label,
        LabelKind.sound => labels.families.soundsBySongId[songId]?.contains(
          key.soundTag,
        ),
        LabelKind.instrument =>
          labels.families.instrumentsBySongId[songId]?.contains(
            key.instrumentTag,
          ),
      } ??
      false;
}

/// Most songs first, then name (spec §6.7). Sound and Instrument labels tie
/// in their fixed order (Party, Acoustic, Electronic; Piano, Synth …), after
/// styles and languages.
List<LabelWithCount> sortByCount(List<LabelWithCount> labels) =>
    labels..sort((a, b) {
      final byCount = b.songCount.compareTo(a.songCount);
      return byCount != 0 ? byCount : _compareNames(a.key, b.key);
    });

int _compareNames(LabelKey a, LabelKey b) {
  final aFamily = a.family;
  final bFamily = b.family;
  if (aFamily == null && bFamily == null) {
    final byName = labelDisplayName(
      a.kind,
      a.label,
    ).compareTo(labelDisplayName(b.kind, b.label));
    return byName != 0 ? byName : a.label.compareTo(b.label);
  }
  if (aFamily == null) return -1;
  if (bFamily == null) return 1;
  final byKind = a.kind.index.compareTo(b.kind.index);
  return byKind != 0 ? byKind : _tagIndex(a).compareTo(_tagIndex(b));
}

int _tagIndex(LabelKey key) =>
    key.soundTag?.index ?? key.instrumentTag?.index ?? -1;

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
  final families = labels.families;
  for (final count in [
    ...families.allSoundCounts,
    ...families.allInstrumentCounts,
  ]) {
    final kind = switch (count.family) {
      TagFamily.sound => LabelKind.sound,
      TagFamily.instrument => LabelKind.instrument,
    };
    counts[LabelKey(kind, count.label)] = count.songCount;
  }
  return counts;
}
