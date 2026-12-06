import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'wordmark_slot.dart';

/// The main shell's top bar (spec §2 "Top app bar"): 64 high under the status bar, a title,
/// and the Stats and Settings buttons. It turns `surfaceContainer` once the content has
/// scrolled.
///
/// Without a back button it is a main tab's small top bar: the title (or Home's wordmark) is
/// always shown, at 22 dp, and is the page's heading. Pushed views have a back button and a
/// 20 dp title that fades in after scrolling, once their large title has moved away (design
/// change 2026-12-05: the main tabs have no large title). A pushed view without a large title
/// (Stats) sets [hasFixedTitle] and shows its title like a main tab, next to the back button.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    this.title,
    this.showsWordmark = false,
    this.isTitleVisible = false,
    this.hasFixedTitle = false,
    this.isScrolled = false,
    this.onBack,
    this.onStats,
    this.onSettings,
    this.actions = const [],
  });

  /// Shown once [isTitleVisible] on pushed views, always on main tabs. Ignored when [showsWordmark] (Home).
  final String? title;

  /// Home: the title slot holds the small wordmark instead of text.
  final bool showsWordmark;

  /// Pushed views only: the title fades in once their large title has scrolled away.
  final bool isTitleVisible;

  /// A pushed view with no large title: its title is always shown, as on a main tab.
  final bool hasFixedTitle;
  final bool isScrolled;

  /// Null hides the back button (main tabs).
  final VoidCallback? onBack;

  /// Null hides the Stats button (on Stats and Settings).
  final VoidCallback? onStats;

  /// Null hides the Settings button (on Settings).
  final VoidCallback? onSettings;

  /// Page buttons after Settings, such as the Playlists tab's "More options" button.
  final List<Widget> actions;

  /// Main tabs, and pushed views without a large title: the title is always shown.
  bool get _isTitleFixed => onBack == null || hasFixedTitle;

  /// The tint fade when the content starts or stops scrolling under the bar.
  static const Duration tintChange = Duration(milliseconds: 250);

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
            style: (_isTitleFixed ? context.appText.mainTabTitle : context.appText.topBarTitle)
                .copyWith(color: colors.onSurface),
          );

    return AnimatedContainer(
      duration: isReduced ? Duration.zero : tintChange,
      color: isScrolled ? colors.surfaceContainer : colors.surface,
      padding: EdgeInsets.only(
        top: statusBar,
        left: AppSizes.topBarSidePadding,
        right: AppSizes.topBarSidePadding,
      ),
      height: statusBar + AppSizes.topBarHeight,
      child: Row(
        children: _withGaps([
          if (onBack != null)
            IconButton(onPressed: onBack, tooltip: l10n.back, icon: const Icon(AppIcons.arrowBack)),
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: onBack == null ? 12 : 0),
              child: _isTitleFixed
                  ? Semantics(header: true, child: titleContent)
                  : AnimatedOpacity(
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
          ...actions,
        ]),
      ),
    );
  }

  /// Design `.topbar { gap: 4px }`: 4 between back, title, Stats, Settings and page actions.
  static List<Widget> _withGaps(List<Widget> items) => [
    for (final (index, item) in items.indexed) ...[
      if (index > 0) const SizedBox(width: AppSizes.topBarItemGap),
      item,
    ],
  ];
}
