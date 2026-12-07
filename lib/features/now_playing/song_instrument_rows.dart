import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../data/logic/labels.dart' show SongFamilyTagView;
import 'song_info_parts.dart';

/// Song info's "Instruments" row (design 2026-12-04): each instrument is a
/// filled AI chip that opens "Wrong instrument?" for that one, and the row has
/// "Wrong?" (or "Change" once fixed). Null when the row is hidden: the song
/// shows no instrument and the user did not fix it (never
/// "unknown"). A fix that left no tag shows "None" with the "Fixed by you"
/// mark, "AI said: …" and Undo.
Widget? songInstrumentsRow({
  required SongFamilyTagView view,
  required void Function(String? tappedTag) onWrong,
  required VoidCallback onUndo,
}) {
  if (view.tags.isEmpty && !view.isFixed) return null;
  return _SongInstrumentsRow(view: view, onWrong: onWrong, onUndo: onUndo);
}

class _SongInstrumentsRow extends StatelessWidget {
  const _SongInstrumentsRow({required this.view, required this.onWrong, required this.onUndo});

  final SongFamilyTagView view;
  final void Function(String? tappedTag) onWrong;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final aiSaid = view.aiTags.isEmpty
        ? l10n.tagFamilyNone
        : [
            for (final tag in view.aiTags) l10n.instrumentTagName(tag),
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
              child: Icon(
                AppIcons.piano,
                size: songInfoRowIconSize,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.songInfoInstrumentsLabel, style: songInfoLabelStyle(context)),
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
                            _TagChip(name: l10n.instrumentTagName(tag), onTap: () => onWrong(tag)),
                        ],
                      ),
                    ),
                  if (view.isFixed) SongInfoFixLine(aiSaid: aiSaid, onUndo: onUndo),
                ],
              ),
            ),
            SongInfoWrongButton(
              isFixed: view.isFixed,
              semanticLabel: l10n.songInfoInstrumentsWrongLabel,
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

/// "Add an instrument": a quiet link while the Instruments row is hidden, at the end of the card
/// with no line above (design `.sty-addtags`: padding 0 8 4 44, 44 high, 13 px, icon 18, gap 4).
/// Null when there is nothing to offer (the row shows, or the song has no instrument scores).
Widget? addInstrumentLink({required SongFamilyTagView view, required VoidCallback onAdd}) {
  if (!view.hasScores || view.tags.isNotEmpty || view.isFixed) return null;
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
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: onAdd,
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
                Text(l10n.songInfoAddInstrument),
              ],
            ),
          ),
        ),
      );
    },
  );
}

const double _addLinksStart = 44;
const double _addLinkHeight = 44;
const double _addLinkIconSize = 18;
