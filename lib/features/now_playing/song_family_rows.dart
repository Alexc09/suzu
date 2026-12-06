import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/enums.dart';
import '../../data/logic/labels.dart' show SongFamilyTagView;
import 'song_info_parts.dart';

/// "Party" or "Piano". (The "Wrong tag?" sheets word tags the same way;
/// features never import each other, and the words live once in the ARB.)
String _tagName(AppLocalizations l10n, TagFamily family, String tag) =>
    switch (family) {
      TagFamily.sound => l10n.soundTagName(tag),
      TagFamily.instrument => l10n.instrumentTagName(tag),
    };

/// Song info's "Sound" or "Instruments" row (design 2026-12-04): each tag
/// is a filled AI chip that opens "Wrong tag?" for that tag, and the row has
/// "Wrong?" (or "Change" once fixed). Null when the row is hidden: the song
/// shows no tag of [view]'s family and the user did not fix it (never
/// "unknown"). A fix that left no tag shows "None" with the "Fixed by you"
/// mark, "AI said: …" and Undo.
Widget? songFamilyRow({
  required TagFamily family,
  required SongFamilyTagView view,
  required void Function(String? tappedTag) onWrong,
  required VoidCallback onUndo,
}) {
  if (view.tags.isEmpty && !view.isFixed) return null;
  return _SongFamilyRow(
    family: family,
    view: view,
    onWrong: onWrong,
    onUndo: onUndo,
  );
}

class _SongFamilyRow extends StatelessWidget {
  const _SongFamilyRow({
    required this.family,
    required this.view,
    required this.onWrong,
    required this.onUndo,
  });

  final TagFamily family;
  final SongFamilyTagView view;
  final void Function(String? tappedTag) onWrong;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final (icon, label) = switch (family) {
      TagFamily.sound => (AppIcons.surroundSound, l10n.songInfoSoundLabel),
      TagFamily.instrument => (AppIcons.piano, l10n.songInfoInstrumentsLabel),
    };
    final aiSaid = view.aiTags.isEmpty
        ? l10n.tagFamilyNone
        : [
            for (final tag in view.aiTags) _tagName(l10n, family, tag),
          ].join(l10n.nowPlayingStyleSeparator);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: songInfoRowIconSize, color: colors.onSurfaceVariant),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (view.tags.isEmpty)
                Text(
                  l10n.tagFamilyNone,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurface,
                  ),
                )
              else
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final tag in view.tags)
                      _TagChip(
                        name: _tagName(l10n, family, tag),
                        onTap: () => onWrong(tag),
                      ),
                  ],
                ),
              if (view.isFixed)
                Wrap(
                  spacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SongInfoFixedMark(label: l10n.nowPlayingFixedByYou),
                    Text(
                      l10n.tagFixAiSaid(aiSaid),
                      style: context.appText.note.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    TextButton(onPressed: onUndo, child: Text(l10n.undo)),
                  ],
                ),
            ],
          ),
        ),
        Semantics(
          label: l10n.songInfoTagRowWrongLabel(family.name),
          button: true,
          excludeSemantics: true,
          child: TextButton(
            onPressed: () => onWrong(null),
            child: Text(
              view.isFixed ? l10n.appSongInfoChange : l10n.appSongInfoWrong,
            ),
          ),
        ),
      ],
    );
  }
}

/// A filled AI chip (spec §2 "AI tag chip"): 32 high inside a 48 dp touch
/// target.
class _TagChip extends StatelessWidget {
  const _TagChip({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  static const double _chipHeight = 32;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Semantics(
      button: true,
      label: l10n.songInfoTagChipLabel(name),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.pillRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.minTouchTarget,
            minWidth: AppSizes.minTouchTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: Container(
              height: _chipHeight,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.secondaryContainer,
                borderRadius: AppRadii.pillRadius,
              ),
              // widthFactor 1: the chip is as wide as its name, not the whole row.
              child: Center(
                widthFactor: 1,
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: colors.onSecondaryContainer,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Add a sound tag" / "Add an instrument": quiet links for the families
/// whose row is hidden. Null when there is nothing to offer (both rows show,
/// or the song has no Sound or Instrument scores).
Widget? addFamilyTagLinks({
  required List<SongFamilyTagView> views,
  required void Function(TagFamily family) onAdd,
}) {
  final missing = [
    for (final view in views)
      if (view.hasScores && view.tags.isEmpty && !view.isFixed) view.family,
  ];
  if (missing.isEmpty) return null;
  return Builder(
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      return Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final family in missing)
            TextButton.icon(
              onPressed: () => onAdd(family),
              icon: const Icon(AppIcons.add),
              label: Text(l10n.songInfoAddTag(family.name)),
            ),
        ],
      );
    },
  );
}
