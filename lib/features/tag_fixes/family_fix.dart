import 'package:flutter/foundation.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/database/enums.dart';

/// What the user picked in a "Wrong sound tag?" or "Wrong instrument?"
/// sheet. Tags are named by their enum name (`party`, `violin`).
@immutable
sealed class FamilyPick {
  const FamilyPick();
}

/// "Not Party" / "No violin".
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
  TagFamily.sound => l10n.soundTagName(tag),
  TagFamily.instrument => l10n.instrumentTagName(tag),
};

/// "Party · Electronic", or "None" for no tags.
String familyTagsText(AppLocalizations l10n, TagFamily family, List<String> tags) => tags.isEmpty
    ? l10n.tagFamilyNone
    : [
        for (final tag in tags) familyTagName(l10n, family, tag),
      ].join(l10n.nowPlayingStyleSeparator);

/// "Not Party" or "No violin".
String removeTagText(AppLocalizations l10n, TagFamily family, String tag) => switch (family) {
  TagFamily.sound => l10n.soundNotTag(l10n.soundTagName(tag)),
  TagFamily.instrument => l10n.instrumentNoTag(l10n.instrumentTagNameLower(tag)),
};

/// The snackbar after a fix (design): "Party removed", "Violin added", or
/// "Sound tags removed" after "None of these".
String familyFixDoneText(AppLocalizations l10n, TagFamily family, FamilyPick pick) =>
    switch (pick) {
      RemoveFamilyTag(:final tag) => l10n.tagFixFamilyTagRemoved(familyTagName(l10n, family, tag)),
      AddFamilyTag(:final tag) => l10n.tagFixFamilyTagAdded(familyTagName(l10n, family, tag)),
      ClearFamilyTags() => l10n.tagFamilyRemoved(family.name),
    };
