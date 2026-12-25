import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/widgets/whole_words.dart';

/// "The AI guessed" card at the top of a "Wrong tag?" sheet (design
/// `.info.sty-guess`): 4 above, padding 12 16, an `auto_awesome` icon 22 in
/// `primary`, 14 to the text, the label 12/16.
class AiGuessCard extends StatelessWidget {
  const AiGuessCard({super.key, required this.children, this.title, this.icon});

  /// The guess lines under "The AI guessed".
  final List<Widget> children;

  /// Another heading, such as "The app guessed" when a rule guessed, not the AI; null keeps
  /// "The AI guessed".
  final String? title;

  /// Another icon when a rule guessed, because the sparkle means the AI; null keeps the sparkle.
  final IconData? icon;

  static const double _iconSize = 22;
  static const double _iconGap = 14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.xs,
        AppSpacing.listSide,
        0,
      ),
      child: Material(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(icon ?? AppIcons.autoAwesome, size: _iconSize, color: colors.primary),
              ),
              const SizedBox(width: _iconGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title ?? l10n.tagFixAiGuessed, style: aiGuessSmallStyle(context)),
                    ...children,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 12/16 muted: the card label, a guess line's group and the rule note.
TextStyle aiGuessSmallStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodySmall!.copyWith(color: context.colors.onSurfaceVariant);

/// The guess itself ("Has singing", "Key: C major"): 15/21 w500 (design
/// `.irow-main b`).
class AiGuessValue extends StatelessWidget {
  const AiGuessValue(this.text, {super.key});

  final String text;

  static const double _lineHeight = 21;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyLarge!;
    return Text(
      text,
      style: base.copyWith(height: _lineHeight / base.fontSize!, color: context.colors.onSurface),
    );
  }
}

/// A muted line under the guess ("76% sure", "Songs show under …"): 4 above,
/// 12/16 (design `.sty-gnote`).
class AiGuessNote extends StatelessWidget {
  const AiGuessNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Text(text, style: aiGuessSmallStyle(context)),
  );
}

/// The guess lines, 4 apart and 4 below the label (design `.sty-g3`).
class AiGuessLines extends StatelessWidget {
  const AiGuessLines({super.key, required this.lines});

  final List<Widget> lines;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < lines.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.xs),
          lines[i],
        ],
      ],
    ),
  );
}

/// "K-pop  Pop  76%" or "Party  Shown  82%" (design `.sty-gl`): the name 15
/// w500, then [detail] 12 muted, the percent 13 muted at the end. A [isLow]
/// line has its name muted at w400.
class AiGuessLine extends StatelessWidget {
  const AiGuessLine({
    super.key,
    required this.name,
    required this.detail,
    required this.percent,
    required this.isLow,
  });

  final String name;
  final String? detail;
  final String percent;
  final bool isLow;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final nameText = Text(
      name,
      style: textTheme.bodyLarge?.copyWith(
        color: isLow ? colors.onSurfaceVariant : colors.onSurface,
        fontWeight: isLow ? FontWeight.w400 : FontWeight.w500,
      ),
    );
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        // Large text has no room for both on one line.
        if (isLargeText)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WholeWords(child: nameText),
                if (detail case final detail?)
                  WholeWords(child: Text(detail, style: aiGuessSmallStyle(context))),
              ],
            ),
          )
        else ...[
          nameText,
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              detail ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: aiGuessSmallStyle(context),
            ),
          ),
        ],
        const SizedBox(width: AppSpacing.sm),
        Text(
          percent,
          style: context.appText.note.copyWith(
            color: colors.onSurfaceVariant,
            fontFeatures: AppFonts.tabularFigures,
          ),
        ),
      ],
    );
  }
}
