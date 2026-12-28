import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';

/// `.st-section`: 16 above, 10 below, text side padding.
class StatsSectionHeading extends StatelessWidget {
  const StatsSectionHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 16, AppSpacing.textSide, 10),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: context.appText.statsSection.copyWith(color: context.colors.onSurface),
      ),
    ),
  );
}

/// The numbers could not be read, with "Try again".
class StatsLoadError extends StatelessWidget {
  const StatsLoadError({super.key, required this.onTryAgain});

  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: AppIcons.errorIcon,
      title: l10n.statsLoadError,
      actions: [
        PillButton(
          label: l10n.homeTryAgain,
          icon: AppIcons.refresh,
          style: PillButtonStyle.tonal,
          onPressed: onTryAgain,
        ),
      ],
    );
  }
}

/// `.st-card`: a rounded `surfaceContainer` card, 16 from the sides, 12 apart.
class StatsCard extends StatelessWidget {
  const StatsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Null is `surfaceContainer`; the hero card uses `secondaryContainer`.
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.md),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? context.colors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.large),
      ),
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// `.st-h`: the card's title, with optional small text or a [tag] at the end.
class StatsCardTitle extends StatelessWidget {
  const StatsCardTitle(this.title, {super.key, this.trailing, this.tag});

  final String title;
  final String? trailing;
  final Widget? tag;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: context.appText.statsCardTitle.copyWith(color: colors.onSurface),
              ),
            ),
          ),
          if (trailing != null)
            // `.dev-sub`: 500 13.
            Text(
              trailing!,
              style: context.appText.rowSubtitle.copyWith(
                fontWeight: FontWeight.w500,
                color: colors.onSurfaceVariant,
              ),
            ),
          ?tag,
        ],
      ),
    );
  }
}

/// `.bar`: a 4 dp `surfaceContainerHigh` track filled in `primary` up to [fraction].
class StatsShareBar extends StatelessWidget {
  const StatsShareBar({super.key, required this.fraction, required this.height});

  final double fraction;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height);
    return Container(
      height: height,
      decoration: BoxDecoration(color: context.colors.surfaceContainerHigh, borderRadius: radius),
      alignment: AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: fraction,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(color: context.colors.primary, borderRadius: radius),
        ),
      ),
    );
  }
}
