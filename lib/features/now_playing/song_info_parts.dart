import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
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
  const SongInfoFixLine({
    super.key,
    required this.aiSaid,
    required this.onUndo,
    this.isAppGuess = false,
  });

  final String aiSaid;

  /// A rule of the app guessed, not the AI: "The app said: …".
  final bool isAppGuess;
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
            isAppGuess ? l10n.songInfoAppSaid(aiSaid) : l10n.tagFixAiSaid(aiSaid),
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

  static String _text(AppLocalizations l10n, {required bool isFixed}) =>
      isFixed ? l10n.appSongInfoChange : l10n.appSongInfoWrong;

  static TextStyle _textStyle(BuildContext context) =>
      context.appText.note.copyWith(fontWeight: FontWeight.w600);

  /// How wide the button is, for a row that decides where to put it.
  static double widthOf(BuildContext context, {required bool isFixed}) {
    final painter = TextPainter(
      text: TextSpan(
        text: _text(AppLocalizations.of(context), isFixed: isFixed),
        style: _textStyle(context),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width + _iconSize + AppSpacing.xs + 2 * _sidePadding;
  }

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
              padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: _textStyle(context),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(AppIcons.edit, size: _iconSize),
                const SizedBox(width: AppSpacing.xs),
                Text(_text(l10n, isFixed: isFixed)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of an info card: icon, label, value, and for an AI tag its hint, "Wrong?" and the
/// "Fixed by you" line.
class SongInfoRow extends StatelessWidget {
  const SongInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.hint,
    this.isHintStrong = false,
    this.isFixed = false,
    this.aiSaid,
    this.isAppGuess = false,
    this.onUndo,
    this.onWrong,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? hint;
  final bool isHintStrong;
  final bool isFixed;

  /// "AI said: …" on a fixed row.
  final String? aiSaid;

  /// "The app said: …" instead, when a rule guessed (the "Long file" row).
  final bool isAppGuess;

  /// "Undo" on a fixed row; null hides it.
  final VoidCallback? onUndo;

  /// "Wrong?" (or "Change" on a fixed row); null hides the button.
  final VoidCallback? onWrong;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final wrong = onWrong;
    final text = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: songInfoLabelStyle(context)),
          Text(value, style: songInfoValueStyle(context, isFixed: isFixed)),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: SongInfoHintBadge(text: hint!, isStrong: isHintStrong),
            ),
          if (isFixed)
            SongInfoFixLine(aiSaid: aiSaid ?? '', onUndo: onUndo, isAppGuess: isAppGuess),
        ],
      ),
    );
    final wrongButton = wrong == null
        ? null
        : SongInfoWrongButton(
            isFixed: isFixed,
            semanticLabel: l10n.songInfoRowWrongLabel(label),
            onPressed: wrong,
          );
    Widget beside() => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: text),
        ?wrongButton,
      ],
    );
    Widget below() => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        text,
        Align(alignment: AlignmentDirectional.centerEnd, child: wrongButton),
      ],
    );
    // "Wrong?" goes under the text when a word does not fit beside it (large text on a narrow
    // phone), instead of breaking the word. The row's padding gives "Wrong?" and Undo room for
    // 48 dp touch areas.
    return MinTouchTargetArea(
      child: Padding(
        padding: wrong == null ? songInfoRowPadding : songInfoTagRowPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: songInfoRowIconSize, color: colors.onSurfaceVariant),
            ),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: wrongButton != null
                  ? LayoutBuilder(
                      builder: (context, constraints) =>
                          _longestWordWidth(context) +
                                  SongInfoWrongButton.widthOf(context, isFixed: isFixed) >
                              constraints.maxWidth
                          ? below()
                          : beside(),
                    )
                  : beside(),
            ),
          ],
        ),
      ),
    );
  }

  /// Of the label, the value and the hint, which has room at its sides.
  double _longestWordWidth(BuildContext context) {
    final hint = this.hint;
    return [
      _longestWordOf(context, label, songInfoLabelStyle(context)),
      _longestWordOf(context, value, songInfoValueStyle(context, isFixed: isFixed)),
      if (hint != null)
        _longestWordOf(context, hint, SongInfoHintBadge.styleOf(context)) +
            2 * SongInfoHintBadge.sidePadding,
    ].reduce(math.max);
  }

  double _longestWordOf(BuildContext context, String text, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.minIntrinsicWidth;
    painter.dispose();
    return width;
  }
}

/// Spec §2 "Hint badge": strong is filled, weak has a dashed border and muted text.
class SongInfoHintBadge extends StatelessWidget {
  const SongInfoHintBadge({super.key, required this.text, required this.isStrong});

  final String text;
  final bool isStrong;

  static const double sidePadding = AppSpacing.sm;

  static TextStyle? styleOf(BuildContext context) => Theme.of(context).textTheme.bodySmall;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: sidePadding, vertical: 2),
      child: Text(
        text,
        style: styleOf(
          context,
        )?.copyWith(color: isStrong ? colors.onSecondaryContainer : colors.onSurfaceVariant),
      ),
    );
    if (!isStrong) {
      return CustomPaint(
        painter: DashedBorderPainter(color: colors.outlineVariant, radius: songInfoBadgeCorner),
        child: label,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: songInfoBadgeRadius,
      ),
      child: label,
    );
  }
}
