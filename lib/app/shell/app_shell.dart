import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../routes.dart';
import '../wiring/app_navigation.dart';
import 'main_tab.dart';

/// The main shell (spec §3): the four tabs, each with its own navigator for pushed views, the
/// mini player slot above the bottom navigation, and the navigation bar itself.
///
/// Tapping another tab clears that tab's pushed views; tapping the current tab pops its pushed
/// views or, at its root, scrolls it to the top.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, this.miniPlayer});

  /// The mini player, or null to hide it (no song yet, empty library).
  final Widget? miniPlayer;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with SingleTickerProviderStateMixin {
  MainTab get _currentTab => ref.read(currentTabProvider);

  final Map<MainTab, GlobalKey<NavigatorState>> _navigatorKeys = {
    for (final tab in MainTab.values)
      tab: GlobalKey<NavigatorState>(debugLabel: 'tab ${tab.name}'),
  };
  final Map<MainTab, ScrollController> _rootScrollControllers = {
    for (final tab in MainTab.values) tab: ScrollController(),
  };

  /// Drives the new tab's entrance: fade in after a short delay and rise 12 dp (spec §1.7).
  late final AnimationController _tabEntrance = AnimationController(
    vsync: this,
    duration: AppMotion.soft.settleDuration,
    value: 1,
  );

  static final _fadeInterval = Interval(
    AppMotion.tabFadeInDelay.inMilliseconds /
        AppMotion.soft.settleDuration.inMilliseconds,
    (AppMotion.tabFadeInDelay + AppMotion.tabFadeIn).inMilliseconds /
        AppMotion.soft.settleDuration.inMilliseconds,
    curve: Curves.easeOut,
  );

  @override
  void dispose() {
    _tabEntrance.dispose();
    for (final controller in _rootScrollControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onTabSelected(int index) {
    final tab = MainTab.values[index];
    final navigator = _navigatorKeys[tab]!.currentState;
    if (tab == _currentTab) {
      if (navigator != null && navigator.canPop()) {
        navigator.popUntil((route) => route.isFirst);
      } else {
        _scrollToTop(tab);
      }
      return;
    }
    navigator?.popUntil((route) => route.isFirst);
    ref.read(currentTabProvider.notifier).select(tab);
    if (AppMotion.isReduced(context)) {
      _tabEntrance.duration = AppMotion.reducedMotionFade;
    } else {
      _tabEntrance.duration = AppMotion.soft.settleDuration;
    }
    _tabEntrance.forward(from: 0);
  }

  void _scrollToTop(MainTab tab) {
    final controller = _rootScrollControllers[tab]!;
    if (!controller.hasClients) return;
    if (AppMotion.isReduced(context)) {
      controller.jumpTo(0);
    } else {
      controller.animateTo(
        0,
        duration: AppMotion.standard.settleDuration,
        curve: AppMotion.standard.curve,
      );
    }
  }

  /// Back pops the current tab's pushed views first; at the tab root Android handles it.
  Widget _tabNavigator(MainTab tab) => NavigatorPopHandler(
    enabled: tab == _currentTab,
    onPopWithResult: (result) => _navigatorKeys[tab]!.currentState?.maybePop(),
    child: Navigator(
      key: _navigatorKeys[tab],
      onGenerateRoute: (settings) => buildTabRoute(
        settings,
        tab: tab,
        rootScrollController: _rootScrollControllers[tab]!,
      ),
    ),
  );

  Widget _entrance(Widget child) {
    final isReduced = AppMotion.isReduced(context);
    final fade = isReduced
        ? _tabEntrance
        : CurvedAnimation(parent: _tabEntrance, curve: _fadeInterval);
    if (isReduced) return FadeTransition(opacity: fade, child: child);
    final rise = CurvedAnimation(
      parent: _tabEntrance,
      curve: AppMotion.soft.curve,
    );
    return FadeTransition(
      opacity: fade,
      child: AnimatedBuilder(
        animation: rise,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, AppMotion.tabRise * (1 - rise.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // A seam (Playlists › "Go to your songs") may switch the tab too.
    ref.listen(currentTabProvider, (previous, next) {
      if (previous != next) _tabEntrance.forward(from: 0);
    });
    ref.watch(currentTabProvider);
    final l10n = AppLocalizations.of(context);
    final miniPlayer = widget.miniPlayer;
    return Scaffold(
      extendBody: true,
      body: _entrance(
        IndexedStack(
          index: _currentTab.index,
          children: [
            for (final tab in MainTab.values)
              TickerMode(
                enabled: tab == _currentTab,
                child: HeroControllerScope.none(child: _tabNavigator(tab)),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (miniPlayer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.miniPlayerSideMargin,
                0,
                AppSizes.miniPlayerSideMargin,
                AppSizes.miniPlayerGapAboveNav,
              ),
              child: miniPlayer,
            ),
          AppBottomNav(
            items: [for (final tab in MainTab.values) tab.navItem(l10n)],
            selectedIndex: _currentTab.index,
            onSelected: _onTabSelected,
          ),
        ],
      ),
    );
  }
}
