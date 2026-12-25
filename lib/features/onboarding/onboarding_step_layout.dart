import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_colors.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/whole_words.dart';

/// The building blocks every onboarding step shares (prototype `tonal-onboarding.css`).

/// A step's icon tile, title (announced as a header) and text (prototype `.ob-head`).
class OnboardingStepHeader extends StatelessWidget {
  const OnboardingStepHeader({
    super.key,
    required this.title,
    required this.message,
    this.icon,
  });

  final String title;
  final String message;
  final IconData? icon;

  static const double _iconTileSize = 56;
  static const double _iconTileRadius = 18;
  static const double _iconSize = 30;
  static const double _iconGap = 20;
  static const double _messageGap = 10;
  static const double _titleLetterSpacing = -0.28;
  static const double _messageSize = 16;
  static const double _messageLineHeight = 24;
  static const double _bottomPadding = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        _bottomPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Container(
              width: _iconTileSize,
              height: _iconTileSize,
              decoration: BoxDecoration(
                color: colors.secondaryContainer,
                borderRadius: BorderRadius.circular(_iconTileRadius),
              ),
              child: Icon(
                icon,
                size: _iconSize,
                color: colors.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: _iconGap),
          ],
          Semantics(
            header: true,
            child: WholeWords(
              child: Text(
                title,
                // Design `letter-spacing: -.01em` (tonal-onboarding.css:31).
                style: textTheme.headlineMedium?.copyWith(
                  color: colors.onSurface,
                  letterSpacing: _titleLetterSpacing,
                ),
              ),
            ),
          ),
          const SizedBox(height: _messageGap),
          Text(
            message,
            // Design 16/24 regular (tonal-onboarding.css:32).
            style: textTheme.bodyLarge?.copyWith(
              fontSize: _messageSize,
              height: _messageLineHeight / _messageSize,
              fontWeight: FontWeight.w400,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// A scrolling step with its buttons pinned at the bottom (prototype `.ob-body` / `.ob-foot`).
class OnboardingStepLayout extends StatelessWidget {
  const OnboardingStepLayout({
    super.key,
    required this.content,
    required this.buttons,
  });

  final List<Widget> content;
  final List<Widget> buttons;

  /// The footer buttons are 52 high (prototype `.ob-foot .pill-btn`).
  static const double buttonMinHeight = 52;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          children: content,
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.listSide,
          AppSpacing.md,
          AppSpacing.listSide,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, button) in buttons.indexed) ...[
              if (index > 0) const SizedBox(height: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: buttonMinHeight),
                child: button,
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

/// One fact: an icon, a bold line and an optional small line.
typedef OnboardingFact = ({IconData icon, String title, String? hint});

/// A card of facts with icons (prototype `.ob-facts`).
class OnboardingFactList extends StatelessWidget {
  const OnboardingFactList({super.key, required this.facts});

  final List<OnboardingFact> facts;

  static const double _hintGap = 2;
  static const double _listVerticalPadding = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final divider = AppColors.of(context).divider;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      padding: const EdgeInsets.symmetric(vertical: _listVerticalPadding),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Column(
        children: [
          for (final (index, fact) in facts.indexed)
            DecoratedBox(
              decoration: BoxDecoration(
                border: index == 0
                    ? null
                    : Border(top: BorderSide(color: divider)),
              ),
              child: MergeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(fact.icon, color: colors.primary),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fact.title,
                              style: context.appText.rowTitle.copyWith(
                                fontWeight: FontWeight.w600,
                                color: colors.onSurface,
                              ),
                            ),
                            if (fact.hint case final hint?) ...[
                              const SizedBox(height: _hintGap),
                              Text(
                                hint,
                                style: context.appText.note.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A small card with an icon and a muted note (prototype `.ob-note`).
class OnboardingNote extends StatelessWidget {
  const OnboardingNote({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        0,
        AppSpacing.listSide,
        AppSpacing.sm,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: _iconSize, color: colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// [text] with each of [boldParts] in bold (first match of each), for steps that name buttons.
TextSpan boldPartsSpan(String text, List<String> boldParts) {
  final spans = <TextSpan>[];
  var rest = text;
  for (final part in boldParts) {
    final start = rest.indexOf(part);
    if (start < 0) continue;
    spans
      ..add(TextSpan(text: rest.substring(0, start)))
      ..add(
        TextSpan(
          text: part,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      );
    rest = rest.substring(start + part.length);
  }
  spans.add(TextSpan(text: rest));
  return TextSpan(children: spans);
}
