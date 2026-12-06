import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../data/database/enums.dart';
import '../../data/logic/labels.dart' show SongFamilyTagView;
import 'song_info_parts.dart';

/// "Party" or "Piano". (The "Wrong tag?" sheets word tags the same way;
/// features never import each other, and the words live once in the ARB.)
String _tagName(AppLocalizations l10n, TagFamily family, String tag) => switch (family) {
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
  return _SongFamilyRow(family: family, view: view, onWrong: onWrong, onUndo: onUndo);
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
    final (icon, label) = switch (family) {
      TagFamily.sound => (AppIcons.surroundSound, l10n.songInfoSoundLabel),
      TagFamily.instrument => (AppIcons.piano, l10n.songInfoInstrumentsLabel),
    };
    final aiSaid = view.aiTags.isEmpty
        ? l10n.tagFamilyNone
        : [
            for (final tag in view.aiTags) _tagName(l10n, family, tag),
          ].join(l10n.nowPlayingStyleSeparator);
    // The row's padding gives the 32 dp chips and buttons room for 48 dp touch areas.
    return MinTouchTargetArea(
      child: Padding(
        padding: songInfoTagRowPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: songInfoRowIconSize, color: colors.onSurfaceVariant),
            ),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: songInfoLabelStyle(context)),
                  if (view.tags.isEmpty)
                    Text(
                      l10n.tagFamilyNone,
                      style: songInfoValueStyle(context, isFixed: view.isFixed),
                    )
                  else
                    // Design `.sty-tchips`: 4 above, 8 between chips and lines.
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final tag in view.tags)
                            _TagChip(name: _tagName(l10n, family, tag), onTap: () => onWrong(tag)),
                        ],
                      ),
                    ),
                  if (view.isFixed) SongInfoFixLine(aiSaid: aiSaid, onUndo: onUndo),
                ],
              ),
            ),
            SongInfoWrongButton(
              isFixed: view.isFixed,
              semanticLabel: l10n.songInfoTagRowWrongLabel(family.name),
              onPressed: () => onWrong(null),
            ),
          ],
        ),
      ),
    );
  }
}

/// A filled AI chip (design `.sty-tchip`): 32 high, padding 0 12, radius 8,
/// 13 w600.
class _TagChip extends StatelessWidget {
  const _TagChip({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Semantics(
      button: true,
      label: l10n.songInfoTagChipLabel(name),
      excludeSemantics: true,
      // 32 high in the layout as designed; the touch area is 48 (the row is a
      // MinTouchTargetArea).
      child: MinTouchTarget(
        child: Material(
          color: colors.secondaryContainer,
          borderRadius: AppRadii.chipRadius,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadii.chipRadius,
            child: Container(
              height: AppSizes.chipHeight,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              // widthFactor 1: the chip is as wide as its name, not the whole row.
              child: Center(
                widthFactor: 1,
                child: Text(
                  name,
                  style: context.appText.note.copyWith(
                    fontWeight: FontWeight.w600,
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
/// whose row is hidden, at the end of the card with no line above (design
/// `.sty-addtags`: padding 0 8 4 44, links 44 high, 13 px, icon 18, gap 4).
/// Null when there is nothing to offer (both rows show, or the song has no
/// Sound or Instrument scores).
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
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          _addLinksStart,
          0,
          AppSpacing.sm,
          AppSpacing.xs,
        ),
        child: Wrap(
          spacing: AppSpacing.xs,
          children: [
            for (final family in missing)
              TextButton(
                onPressed: () => onAdd(family),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, _addLinkHeight),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: context.appText.note.copyWith(fontWeight: FontWeight.w600),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(AppIcons.add, size: _addLinkIconSize),
                    const SizedBox(width: AppSpacing.xs),
                    Text(l10n.songInfoAddTag(family.name)),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}

const double _addLinksStart = 44;
const double _addLinkHeight = 44;
const double _addLinkIconSize = 18;
