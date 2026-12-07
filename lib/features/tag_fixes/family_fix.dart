import 'package:flutter/foundation.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/database/enums.dart';

/// What the user picked in "Wrong instrument?". Tags are named by
/// their enum name (`violin`).
@immutable
sealed class FamilyPick {
  const FamilyPick();
}

/// "No violin".
final class RemoveFamilyTag extends FamilyPick {
  const RemoveFamilyTag(this.tag);
  final String tag;
  @override
  bool operator ==(Object other) => other is RemoveFamilyTag && other.tag == tag;
  @override
  int get hashCode => Object.hash(RemoveFamilyTag, tag);
}

/// A tag from "Add a missing one".
final class AddFamilyTag extends FamilyPick {
  const AddFamilyTag(this.tag);
  final String tag;
  @override
  bool operator ==(Object other) => other is AddFamilyTag && other.tag == tag;
  @override
  int get hashCode => Object.hash(AddFamilyTag, tag);
}

/// "None of these / don't tag".
final class ClearFamilyTags extends FamilyPick {
  const ClearFamilyTags();
  @override
  bool operator ==(Object other) => other is ClearFamilyTags;
  @override
  int get hashCode => (ClearFamilyTags).hashCode;
}

/// The song's tags after [pick], from the tags it shows now ([current]).
List<String> tagsAfterPick(List<String> current, FamilyPick pick) => switch (pick) {
  RemoveFamilyTag(:final tag) => [
    for (final t in current)
      if (t != tag) t,
  ],
  AddFamilyTag(:final tag) => [...current, if (!current.contains(tag)) tag],
  ClearFamilyTags() => const [],
};

/// The tags the sheet offers to remove: the tapped tag first, then the rest
/// in the order Song info shows them.
List<String> removableTags(List<String> current, String? tappedTag) => [
  if (tappedTag != null && current.contains(tappedTag)) tappedTag,
  for (final tag in current)
    if (tag != tappedTag) tag,
];

/// "Party" or "Piano".
String familyTagName(AppLocalizations l10n, TagFamily family, String tag) => switch (family) {
  TagFamily.mood => l10n.moodName(tag),
  TagFamily.instrument => l10n.instrumentTagName(tag),
};

/// "Happy · Party", or "None" for no tags.
String familyTagsText(AppLocalizations l10n, TagFamily family, List<String> tags) => tags.isEmpty
    ? l10n.tagFamilyNone
    : [
        for (final tag in tags) familyTagName(l10n, family, tag),
      ].join(l10n.nowPlayingStyleSeparator);

/// "Mood set to Sad · Acoustic", or "Mood tags removed" when none is on.
String moodFixDoneText(AppLocalizations l10n, List<String> moods) => moods.isEmpty
    ? l10n.tagFamilyRemoved(TagFamily.mood.name)
    : l10n.tagFixMoodSet(familyTagsText(l10n, TagFamily.mood, moods));

/// The snackbar after an instrument fix (design): "Violin removed", "Violin added", or
/// "Instrument tags removed" after "None of these".
String familyFixDoneText(AppLocalizations l10n, TagFamily family, FamilyPick pick) =>
    switch (pick) {
      RemoveFamilyTag(:final tag) => l10n.tagFixFamilyTagRemoved(familyTagName(l10n, family, tag)),
      AddFamilyTag(:final tag) => l10n.tagFixFamilyTagAdded(familyTagName(l10n, family, tag)),
      ClearFamilyTags() => l10n.tagFamilyRemoved(family.name),
    };
