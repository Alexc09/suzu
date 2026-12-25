import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'dashed_border.dart';
import 'whole_words.dart';

/// How sure the AI is about a song's style (spec §2 "AI tag chip"). Which score gives which
/// level is decided by the caller (spec §6.2), not here.
enum AiTagConfidence { sure, maybe, unsure, fixedByYou }

/// The style chip on Now playing. Confident and fixed chips are filled; unsure ones have a
/// dashed border and muted text. 32 high with a 48 dp touch target.
class AiTagChip extends StatelessWidget {
  const AiTagChip({
    super.key,
    required this.confidence,
    required this.styleNames,
    this.onTap,
    this.isMix = false,
  });

  final AiTagConfidence confidence;

  /// A long file of many songs (design §1k): "Mix of many songs", or "Mix · Ambient" when the
  /// style is fairly sure, with no fill and no dashed border. A style the user fixed still shows
  /// as fixed.
  final bool isMix;

  /// Style names, joined with " · ". Ignored when [confidence] is [AiTagConfidence.unsure].
  final List<String> styleNames;
  final VoidCallback? onTap;

  /// Invisible room above and below, which makes the touch target 48 high.
  static const double touchRoom = 8;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final styles = styleNames.join(l10n.nowPlayingStyleSeparator);
    final showsMix = isMix && confidence != AiTagConfidence.fixedByYou;
    final isFilled =
        !showsMix &&
        (confidence == AiTagConfidence.sure || confidence == AiTagConfidence.fixedByYou);

    final (icon, label) = switch (confidence) {
      _ when showsMix => (
        AppIcons.queueMusic,
        confidence == AiTagConfidence.sure && styleNames.isNotEmpty
            ? l10n.aiTagMixStyle(styleNames.first)
            : l10n.aiTagMix,
      ),
      AiTagConfidence.sure => (AppIcons.autoAwesome, l10n.aiTagSure(styles)),
      AiTagConfidence.maybe => (AppIcons.help, l10n.aiTagMaybe(styles)),
      AiTagConfidence.unsure => (AppIcons.help, l10n.aiTagUnsure),
      AiTagConfidence.fixedByYou => (AppIcons.done, l10n.aiTagSure(styles)),
    };
    final semanticLabel = confidence == AiTagConfidence.fixedByYou
        ? l10n.aiTagFixedByYou(styles)
        : label;
    final foreground = isFilled
        ? colors.onSecondaryContainer
        : showsMix
        ? colors.onSurface
        : colors.onSurfaceVariant;

    final chip = Container(
      constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: isFilled
          ? BoxDecoration(color: colors.secondaryContainer, borderRadius: AppRadii.chipRadius)
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, fill: isFilled ? 1 : 0, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: WholeWords(
              child: Text(
                label,
                style: context.appText.tagChip.copyWith(
                  fontWeight: FontWeight.w400,
                  color: foreground,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      onTap: onTap,
      onTapHint: onTap == null ? null : l10n.aiTagOpenHint,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: touchRoom),
          child: isFilled || showsMix
              ? chip
              : CustomPaint(
                  painter: DashedBorderPainter(color: colors.outlineVariant, radius: AppRadii.chip),
                  child: chip,
                ),
        ),
      ),
    );
  }
}
