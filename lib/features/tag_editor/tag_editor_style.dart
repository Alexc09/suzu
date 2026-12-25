import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

// The tag editor's own sizes and text styles (design tonal-tageditor.css), where they differ
// from the app's shared ones.

/// Save in the top bar and the suggestion buttons (`.te-save`, `.te-sugg .pill-btn`).
const double tagEditorButtonHeight = 44;

/// The outlined fields' radius (`.te-box`) and their fixed end gap for the undo button.
const double tagFieldRadius = 12;
const double tagFieldEndGap = 52;

/// Half of a field's label stands above the field's line. The gaps above a field hold that at normal
/// text size; this is what large text needs more.
double tagFieldLabelRoom(BuildContext context) {
  const halfLabel = 8.0;
  return math.max(0, MediaQuery.textScalerOf(context).scale(halfLabel) - halfLabel);
}

TextStyle _style(String family, double size, double lineHeight, FontWeight weight) => TextStyle(
  fontFamily: family,
  fontFamilyFallback: AppFonts.displayFallback,
  fontSize: size,
  height: lineHeight / size,
  fontWeight: weight,
);

abstract final class TagEditorText {
  /// Head title (`.te-head-main b`): 650 17/22 display.
  static final TextStyle headTitle = _style(AppFonts.display, 17, 22, AppFontWeights.semiBoldPlus);

  /// Head song list (`.te-songs`): 13/19.
  static final TextStyle songList = _style(AppFonts.body, 13, 19, FontWeight.w400);

  /// Backup note title (`.te-safe b`): 650 15/20 body.
  static final TextStyle backupTitle = _style(AppFonts.body, 15, 20, AppFontWeights.semiBoldPlus);

  /// Field value (`.te-f input`): 400 16/22.
  static final TextStyle fieldValue = _style(AppFonts.body, 16, 22, FontWeight.w400);

  /// Lyrics value (`.te-lyr textarea`): 400 15/22.
  static final TextStyle lyricsValue = _style(AppFonts.body, 15, 22, FontWeight.w400);

  /// Material draws a label that sits on the field's line at this size, so the label and its mark
  /// are made larger to come out at the design's size.
  static const double floatingLabelScale = 0.75;

  /// Floating label (`.te-l`): 12/16.
  static final TextStyle fieldLabel = _style(
    AppFonts.body,
    12 / floatingLabelScale,
    16 / floatingLabelScale,
    FontWeight.w400,
  );

  /// "Changed" mark (`.te-ch`): 600 11/16.
  static final TextStyle changedMark = _style(
    AppFonts.body,
    11 / floatingLabelScale,
    16 / floatingLabelScale,
    FontWeight.w600,
  );

  /// Help, error and suggestion notes (`.te-help`, `.te-sugg small`): 12/17.
  static final TextStyle help = _style(AppFonts.body, 12, 17, FontWeight.w400);

  /// Name chips (`.te-chip`): 14/18.
  static final TextStyle chip = _style(AppFonts.body, 14, 18, FontWeight.w400);

  /// Group headings (`.sgroup-h`): 650 13/1.
  static final TextStyle groupHeading = _style(
    AppFonts.body,
    13,
    13,
    AppFontWeights.semiBoldPlus,
  ).copyWith(letterSpacing: 0.26);

  /// Info card rows (`.irow-main small`, `.irow-main b`), and the path of a failed file.
  static final TextStyle infoLabel = _style(AppFonts.body, 12, 16, FontWeight.w400);
  static final TextStyle infoValue = _style(AppFonts.body, 15, 21, FontWeight.w500);
  static final TextStyle filePath = _style(AppFonts.body, 12, 16, FontWeight.w400);
}

/// A group heading (`.sgroup-h`: padding 12 20 8, 650 13/1 primary): "Tags", "Cover",
/// "Lyrics", "Couldn’t be changed" (24 from the left in the result sheet).
class TagGroupHeading extends StatelessWidget {
  const TagGroupHeading(this.text, {super.key, this.start = AppSpacing.textSide});

  final String text;
  final double start;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(
      start,
      AppSpacing.md,
      AppSpacing.textSide,
      AppSpacing.sm,
    ),
    child: Semantics(
      header: true,
      child: Text(text, style: TagEditorText.groupHeading.copyWith(color: context.colors.primary)),
    ),
  );
}

/// A card of rows with hairlines between them (`.info`): the confirm sheet's change lines.
class TagRowsCard extends StatelessWidget {
  const TagRowsCard({super.key, required this.children, required this.color, this.margin});

  final List<Widget> children;
  final Color color;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // `color-mix(in oklch, var(--outline) 55%, transparent)`.
    final divider = Divider(height: 1, thickness: 1, color: colors.outline.withValues(alpha: 0.55));
    return Container(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: color, borderRadius: AppRadii.cardRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, child) in children.indexed) ...[if (index > 0) divider, child],
        ],
      ),
    );
  }
}
