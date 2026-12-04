import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'wordmark_slot.dart';

/// The main shell's top bar (spec §2 "Top app bar"): 64 high under the status bar, a back
/// button on pushed views, a title that fades in after scrolling, and the Stats and Settings
/// buttons. It turns `surfaceContainer` once the content has scrolled.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    this.title,
    this.showsWordmark = false,
    this.isTitleVisible = false,
    this.isScrolled = false,
    this.onBack,
    this.onStats,
    this.onSettings,
  });

  /// Shown once [isTitleVisible]. Ignored when [showsWordmark] (Home).
  final String? title;

  /// Home: the title slot holds the small wordmark instead of text.
  final bool showsWordmark;
  final bool isTitleVisible;
  final bool isScrolled;

  /// Null hides the back button (main tabs).
  final VoidCallback? onBack;

  /// Null hides the Stats button (on Stats and Settings).
  final VoidCallback? onStats;

  /// Null hides the Settings button (on Settings).
  final VoidCallback? onSettings;

  static const Duration _tintChange = Duration(milliseconds: 250);

  /// The title rises about 6 dp (a quarter of its 24 dp line) as it fades in.
  static const double _titleRiseFraction = 0.25;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final statusBar = MediaQuery.paddingOf(context).top;
    final isReduced = AppMotion.isReduced(context);

    final Widget titleContent = showsWordmark
        ? const Align(
            alignment: AlignmentDirectional.centerStart,
            child: WordmarkSlot(isSmall: true),
          )
        : Text(
            title ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.appText.topBarTitle.copyWith(color: colors.onSurface),
          );

    return AnimatedContainer(
      duration: isReduced ? Duration.zero : _tintChange,
      color: isScrolled ? colors.surfaceContainer : colors.surface,
      padding: EdgeInsets.only(
        top: statusBar,
        left: AppSizes.topBarSidePadding,
        right: AppSizes.topBarSidePadding,
      ),
      height: statusBar + AppSizes.topBarHeight,
      child: Row(
        children: [
          if (onBack != null)
            IconButton(onPressed: onBack, tooltip: l10n.back, icon: const Icon(AppIcons.arrowBack)),
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: onBack == null ? 12 : 0),
              child: AnimatedOpacity(
                opacity: isTitleVisible ? 1 : 0,
                duration: AppMotion.reducedMotionFade,
                child: AnimatedSlide(
                  offset: Offset(0, isTitleVisible || isReduced ? 0 : _titleRiseFraction),
                  duration: AppMotion.standard.settleDuration,
                  curve: AppMotion.standard.curve,
                  child: ExcludeSemantics(excluding: !isTitleVisible, child: titleContent),
                ),
              ),
            ),
          ),
          if (onStats != null)
            IconButton(
              onPressed: onStats,
              tooltip: l10n.topBarStats,
              icon: const Icon(AppIcons.barChart),
            ),
          if (onSettings != null)
            IconButton(
              onPressed: onSettings,
              tooltip: l10n.topBarSettings,
              icon: const Icon(AppIcons.settings),
            ),
        ],
      ),
    );
  }
}
