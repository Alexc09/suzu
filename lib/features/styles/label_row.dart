import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pressable.dart';
import 'package:music_player/data/database/enums.dart';

import 'styles_state.dart';

/// "84 songs", or "84 songs so far" while analysis runs.
String labelSongCountText(
  AppLocalizations l10n,
  int count, {
  required bool isAnalysing,
}) => isAnalysing ? l10n.stylesSongsSoFar(count) : l10n.songCount(count);

/// "Pop · 84 songs" or "Language sung · 84 songs".
String labelMetaText(
  AppLocalizations l10n,
  LabelKey key,
  int count, {
  required bool isAnalysing,
}) {
  final songs = labelSongCountText(l10n, count, isAnalysing: isAnalysing);
  final group = key.kind == LabelKind.language
      ? l10n.stylesLanguageSung
      : key.styleGroup;
  return group == null ? songs : l10n.stylesLabelMeta(group, songs);
}

IconData labelIcon(LabelKind kind) => switch (kind) {
  LabelKind.style => AppIcons.graphicEq,
  LabelKind.language => AppIcons.translate,
};

/// A label row on the Styles tab (spec §4.4): an optional drag handle, a
/// tile, the name, "Pop · 84 songs" and a chevron.
class LabelRow extends StatelessWidget {
  const LabelRow({
    super.key,
    required this.labelKey,
    required this.meta,
    required this.onTap,
    this.dragHandle,
  });

  final LabelKey labelKey;
  final String meta;
  final VoidCallback onTap;

  /// The pinned rows' handle (44 × 72); null for other rows.
  final Widget? dragHandle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    return Pressable(
      onTap: onTap,
      pressedScale: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: dragHandle == null ? AppSpacing.listSide : 0,
            end: AppSpacing.listSide,
          ),
          child: Row(
            children: [
              ?dragHandle,
              Container(
                width: AppSizes.rowCover,
                height: AppSizes.rowCover,
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: BorderRadius.circular(AppRadii.cover),
                ),
                child: Icon(
                  labelIcon(labelKey.kind),
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      labelKey.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.rowTitle.copyWith(color: colors.onSurface),
                    ),
                    Text(
                      meta,
                      style: text.rowSubtitle.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
