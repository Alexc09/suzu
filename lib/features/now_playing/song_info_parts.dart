import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/min_touch_target.dart';

/// Hint badges and the "Fixed by you" mark have radius 6 (spec §2).
const double songInfoBadgeCorner = 6;
const BorderRadius songInfoBadgeRadius = BorderRadius.all(Radius.circular(songInfoBadgeCorner));

/// Info block rows: icon 22 (spec §2 "Info block").
const double songInfoRowIconSize = 22;

/// Icon → text in an info row (design `.irow` gap 14).
const double songInfoRowIconGap = 14;

/// Info rows: 12 above and below, 16 at the sides (design `.irow`); tag rows
/// keep 8 at the end, where the "Wrong?" button sits (`.sty-tag`).
const EdgeInsetsDirectional songInfoRowPadding = EdgeInsetsDirectional.symmetric(
  horizontal: AppSpacing.lg,
  vertical: AppSpacing.md,
);
const EdgeInsetsDirectional songInfoTagRowPadding = EdgeInsetsDirectional.fromSTEB(
  AppSpacing.lg,
  AppSpacing.md,
  AppSpacing.sm,
  AppSpacing.md,
);

/// The row value is 15/21 (design `.irow-main b`).
const double _valueLineHeight = 21;

/// The row label ("Style"): 12/16, weight 400 (design `.irow-main small`).
TextStyle songInfoLabelStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall!.copyWith(color: context.colors.onSurfaceVariant);

/// The row value: 15/21 w500, w600 once the user fixed it (design
/// `.irow-main b`, `.sty-tag.is-fixed`).
TextStyle songInfoValueStyle(BuildContext context, {bool isFixed = false}) {
  final base = Theme.of(context).textTheme.bodyLarge!;
  return base.copyWith(
    height: _valueLineHeight / base.fontSize!,
    fontWeight: isFixed ? FontWeight.w600 : FontWeight.w500,
    color: context.colors.onSurface,
  );
}

/// Spec §2 "Fixed by you" mark: 24 high, radius 6, padding 0 8 0 6, icon 16,
/// text 12 w600 (design `.sty-fixed`).
class SongInfoFixedMark extends StatelessWidget {
  const SongInfoFixedMark({super.key, required this.label});

  static const double _height = 24;
  static const double _iconSize = 16;
  static const double _startPadding = 6;

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      height: _height,
      padding: const EdgeInsetsDirectional.fromSTEB(_startPadding, 0, AppSpacing.sm, 0),
      decoration: BoxDecoration(color: colors.primary, borderRadius: songInfoBadgeRadius),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.done, size: _iconSize, color: colors.onPrimary),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: colors.onPrimary, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// The line under a fixed value: "Fixed by you", "AI said: …" and "Undo"
/// (design `.sty-fixline`: 6 above, gaps 4 down and 10 across). [onUndo]
/// null leaves the Undo button out.
class SongInfoFixLine extends StatelessWidget {
  const SongInfoFixLine({super.key, required this.aiSaid, required this.onUndo});

  final String aiSaid;
  final VoidCallback? onUndo;

  static const double _topGap = 6;
  static const double _acrossGap = 10;
  static const double _undoHeight = 32;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: _topGap),
      child: Wrap(
        spacing: _acrossGap,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SongInfoFixedMark(label: l10n.nowPlayingFixedByYou),
          Text(
            l10n.tagFixAiSaid(aiSaid),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
          if (onUndo != null)
            // 32 high in the layout as designed; the touch area is 48 (the row is a
            // MinTouchTargetArea).
            MinTouchTarget(
              child: TextButton(
                onPressed: onUndo,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, _undoHeight),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: context.appText.note.copyWith(fontWeight: FontWeight.w600),
                ),
                child: Text(l10n.undo),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Wrong?" or "Change" at the end of a tag row: 32 high, padding 0 10, an
/// `edit` icon 16, 13 w600 in `primary`, 4 below the row top (design
/// `.sty-wrong`).
class SongInfoWrongButton extends StatelessWidget {
  const SongInfoWrongButton({
    super.key,
    required this.isFixed,
    required this.semanticLabel,
    required this.onPressed,
  });

  final bool isFixed;
  final String semanticLabel;
  final VoidCallback onPressed;

  static const double _height = 32;
  static const double _sidePadding = 10;
  static const double _iconSize = 16;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Semantics(
        label: semanticLabel,
        button: true,
        excludeSemantics: true,
        // 32 high in the layout as designed; the touch area is 48 (the row is a
        // MinTouchTargetArea).
        child: MinTouchTarget(
          child: TextButton(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, _height),
              fixedSize: const Size.fromHeight(_height),
              padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: context.appText.note.copyWith(fontWeight: FontWeight.w600),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(AppIcons.edit, size: _iconSize),
                const SizedBox(width: AppSpacing.xs),
                Text(isFixed ? l10n.appSongInfoChange : l10n.appSongInfoWrong),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
