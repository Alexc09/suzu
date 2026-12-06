import 'package:flutter/material.dart';

import '../navigation/shell_routes.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'app_top_bar.dart';

/// Which top-bar buttons a page shows (spec §2 "Top app bar": Settings hides both, Stats hides
/// the Stats button).
enum TopBarButtons { statsAndSettings, settingsOnly, none }

/// The layout of a main tab or a pushed view inside the shell: the top bar over a scroll view,
/// with the bar tinting after 4 dp of scroll. The back button shows whenever this view can be
/// popped. A main tab (no back button) has the small top bar: its title is always in the bar
/// and the page has no large title. A pushed view shows a [LargePageTitle] in [slivers], and
/// the bar title fades in after 44 dp of scroll, unless [hasLargeTitle] is false (Stats): then
/// its title is always in the bar, as on a main tab. The last item clears the mini player and
/// bottom navigation (the shell reports their height as bottom padding).
///
/// To keep a part (a search field, the Library tabs) on screen under the top bar while the rest
/// scrolls, put a [TabPagePinnedHeader] in [slivers]. It tints with the top bar.
class TabPageScaffold extends StatefulWidget {
  const TabPageScaffold({
    super.key,
    required this.slivers,
    this.title,
    this.showsWordmark = false,
    this.hasLargeTitle = true,
    this.buttons = TopBarButtons.statsAndSettings,
    this.scrollController,
    this.topBarActions = const [],
  });

  /// The top bar title: always shown on a main tab, after scrolling on a pushed view (which
  /// also shows it as a large title in [slivers]).
  final String? title;

  /// Home: the top bar shows the small wordmark in place of a title.
  final bool showsWordmark;

  /// Pushed views only. False: [slivers] hold no [LargePageTitle] and the top bar always shows
  /// [title] (the user did not want a page's title shown twice).
  final bool hasLargeTitle;
  final TopBarButtons buttons;

  /// Page buttons in the top bar after Settings (Playlists: "More options").
  final List<Widget> topBarActions;
  final List<Widget> slivers;

  /// Lets the shell scroll a tab back to the top when its nav item is tapped again.
  final ScrollController? scrollController;

  @override
  State<TabPageScaffold> createState() => _TabPageScaffoldState();
}

class _TabPageScaffoldState extends State<TabPageScaffold> {
  bool _isScrolled = false;
  bool _isTitleVisible = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) return false;
    final offset = notification.metrics.pixels;
    final isScrolled = offset > AppSizes.topBarTintAfterScroll;
    final isTitleVisible = offset > AppSizes.topBarTitleAfterScroll;
    if (isScrolled != _isScrolled || isTitleVisible != _isTitleVisible) {
      setState(() {
        _isScrolled = isScrolled;
        _isTitleVisible = isTitleVisible;
      });
    }
    return false;
  }

  bool get _hasPinnedHeader => widget.slivers.any((sliver) => sliver is TabPagePinnedHeader);

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    // Asks this page's own route: a sheet open on top lets the navigator pop, but not the page.
    final canGoBack = ModalRoute.of(context)?.canPop ?? navigator.canPop();
    final padding = MediaQuery.paddingOf(context);
    final topBarHeight = padding.top + AppSizes.topBarHeight;
    final showsStats = widget.buttons == TopBarButtons.statsAndSettings;
    final showsSettings = widget.buttons != TopBarButtons.none;

    return ColoredBox(
      color: context.colors.surface,
      child: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: _TopBarTintScope(
                isScrolled: _isScrolled,
                child: CustomScrollView(
                  controller: widget.scrollController,
                  slivers: [
                    // A pinned header pins under the pinned top-bar space instead of behind the
                    // bar; without one the space scrolls away as before.
                    if (_hasPinnedHeader)
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _TopBarSpaceDelegate(topBarHeight),
                      )
                    else
                      SliverToBoxAdapter(child: SizedBox(height: topBarHeight)),
                    ...widget.slivers,
                    SliverToBoxAdapter(
                      child: SizedBox(height: padding.bottom + AppSizes.scrollEndGap),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AppTopBar(
              title: widget.title,
              showsWordmark: widget.showsWordmark,
              isScrolled: _isScrolled,
              isTitleVisible: _isTitleVisible,
              hasFixedTitle: !widget.hasLargeTitle,
              onBack: canGoBack ? () => navigator.maybePop() : null,
              onStats: showsStats ? () => navigator.pushNamed(ShellRoutes.stats) : null,
              onSettings: showsSettings ? () => navigator.pushNamed(ShellRoutes.settings) : null,
              actions: widget.topBarActions,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tells a [TabPagePinnedHeader] whether the page has scrolled, so it tints with the top bar.
class _TopBarTintScope extends InheritedWidget {
  const _TopBarTintScope({required this.isScrolled, required super.child});

  final bool isScrolled;

  static bool isScrolledOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TopBarTintScope>()?.isScrolled ?? false;

  @override
  bool updateShouldNotify(_TopBarTintScope oldWidget) => isScrolled != oldWidget.isScrolled;
}

/// A part of a [TabPageScaffold] page that scrolls with the page until it reaches the top bar,
/// then stays pinned under it. It is as tall as its [child] (which grows with the text size).
/// It paints on the page's surface colour, and on the top bar's tint once the page has
/// scrolled, so rows scroll out of sight behind it and the bar and this part read as one block.
class TabPagePinnedHeader extends StatelessWidget {
  const TabPagePinnedHeader({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isScrolled = _TopBarTintScope.isScrolledOf(context);
    return PinnedHeaderSliver(
      child: AnimatedContainer(
        duration: AppMotion.isReduced(context) ? Duration.zero : AppTopBar.tintChange,
        color: isScrolled ? colors.surfaceContainer : colors.surface,
        child: child,
      ),
    );
  }
}

/// Empty space the size of the top bar, kept pinned so a [TabPagePinnedHeader] stacks under it.
class _TopBarSpaceDelegate extends SliverPersistentHeaderDelegate {
  _TopBarSpaceDelegate(this.height);

  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      const SizedBox.expand();

  @override
  bool shouldRebuild(_TopBarSpaceDelegate oldDelegate) => height != oldDelegate.height;
}

/// The large page title of a pushed view, under the top bar (Figtree 700 34/39, max 2 lines;
/// spec §1.3). Main tabs have none: their title is in the top bar.
class LargePageTitle extends StatelessWidget {
  const LargePageTitle(this.title, {super.key, this.subtitle});

  final String title;

  /// A muted 14/20 line under the title ("Smart playlist · Built from rules you set"): 6 under
  /// the title and 18 above the next part (design `.large-sub { margin: -14px 20px 18px }`).
  final String? subtitle;

  static const double _titleBottom = 20;
  static const double _subtitleTop = 6;
  static const double _subtitleBottom = 18;
  static const double _subtitleSize = 14;
  static const double _subtitleLineHeight = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final titleText = Semantics(
      header: true,
      child: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.displaySmall?.copyWith(color: colors.onSurface),
      ),
    );
    final sub = subtitle;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        8,
        AppSpacing.textSide,
        sub == null ? _titleBottom : _subtitleBottom,
      ),
      child: sub == null
          ? titleText
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleText,
                const SizedBox(height: _subtitleTop),
                Text(
                  sub,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: _subtitleSize,
                    height: _subtitleLineHeight / _subtitleSize,
                    fontWeight: FontWeight.w400,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
    );
  }
}
