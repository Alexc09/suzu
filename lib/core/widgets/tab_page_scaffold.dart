import 'package:flutter/material.dart';

import '../navigation/shell_routes.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'app_top_bar.dart';

/// Which top-bar buttons a page shows (spec §2 "Top app bar": Settings hides both, Stats hides
/// the Stats button).
enum TopBarButtons { statsAndSettings, settingsOnly, none }

/// The layout of a main tab or a pushed view inside the shell: the top bar over a scroll view,
/// with the bar tinting after 4 dp and the title fading in after 44 dp of scroll. The back
/// button shows whenever this view can be popped. The last item clears the mini player and
/// bottom navigation (the shell reports their height as bottom padding).
class TabPageScaffold extends StatefulWidget {
  const TabPageScaffold({
    super.key,
    required this.slivers,
    this.title,
    this.showsWordmark = false,
    this.buttons = TopBarButtons.statsAndSettings,
    this.scrollController,
  });

  /// Shown in the top bar after scrolling. Pages also show it as a large title in [slivers].
  final String? title;

  /// Home: the top bar shows the small wordmark after scrolling.
  final bool showsWordmark;
  final TopBarButtons buttons;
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

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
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
              child: CustomScrollView(
                controller: widget.scrollController,
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: topBarHeight)),
                  ...widget.slivers,
                  SliverToBoxAdapter(
                    child: SizedBox(height: padding.bottom + AppSizes.scrollEndGap),
                  ),
                ],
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
              onBack: navigator.canPop() ? () => navigator.maybePop() : null,
              onStats: showsStats ? () => navigator.pushNamed(ShellRoutes.stats) : null,
              onSettings: showsSettings ? () => navigator.pushNamed(ShellRoutes.settings) : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// The large page title under the top bar (Figtree 700 34/39, max 2 lines; spec §1.3).
class LargePageTitle extends StatelessWidget {
  const LargePageTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 8, AppSpacing.textSide, 20),
    child: Semantics(
      header: true,
      child: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.displaySmall?.copyWith(color: context.colors.onSurface),
      ),
    ),
  );
}
