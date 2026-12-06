import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/selection/song_selection.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/app_nav_rail.dart';
import '../routes.dart';
import '../selection/leave_selection_observer.dart';
import '../selection/selection_action_bar.dart';
import '../selection/selection_slide.dart';
import '../selection/selection_top_bar.dart';
import '../wiring/app_navigation.dart';
import 'main_tab.dart';

/// Builds a tab navigator's pages ([buildTabRoute] in the app).
typedef TabRouteBuilder =
    Route<void> Function(
      RouteSettings settings, {
      required MainTab tab,
      required ScrollController rootScrollController,
    });

/// The main shell (spec §3): the four tabs, each with its own navigator for pushed views, the
/// mini player slot above the bottom navigation, and the navigation bar itself.
///
/// Tapping another tab clears that tab's pushed views; tapping the current tab pops its pushed
/// views or, at its root, scrolls it to the top.
///
/// In selection mode (design tonal-select.js) a contextual bar covers the page's top bar and an
/// action bar replaces the mini player and the nav bar. Back, switching tab, leaving the page,
/// or anything that covers the whole shell (Now playing) leaves selection mode.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, this.miniPlayer, this.tabRouteBuilder = buildTabRoute});

  /// The mini player, or null to hide it (no song yet, empty library).
  final Widget? miniPlayer;

  /// The tabs' pages; tests put their own pages in the tabs.
  final TabRouteBuilder tabRouteBuilder;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with SingleTickerProviderStateMixin {
  MainTab get _currentTab => ref.read(currentTabProvider);

  final Map<MainTab, GlobalKey<NavigatorState>> _navigatorKeys = {
    for (final tab in MainTab.values) tab: GlobalKey<NavigatorState>(debugLabel: 'tab ${tab.name}'),
  };
  final Map<MainTab, ScrollController> _rootScrollControllers = {
    for (final tab in MainTab.values) tab: ScrollController(),
  };
  late final Map<MainTab, NavigatorObserver> _leaveSelectionObservers = {
    for (final tab in MainTab.values) tab: LeaveSelectionObserver(_leaveSelection),
  };

  /// Drives the new tab's entrance: fade in after a short delay and rise 12 dp (spec §1.7).
  late final AnimationController _tabEntrance = AnimationController(
    vsync: this,
    duration: AppMotion.soft.settleDuration,
    value: 1,
  );

  static final _fadeInterval = Interval(
    AppMotion.tabFadeInDelay.inMilliseconds / AppMotion.soft.settleDuration.inMilliseconds,
    (AppMotion.tabFadeInDelay + AppMotion.tabFadeIn).inMilliseconds /
        AppMotion.soft.settleDuration.inMilliseconds,
    curve: Curves.easeOut,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tickers stop only when an opaque page covers the whole shell (Now playing, pushed on the
    // root navigator); menus and sheets leave them running.
    final isCovered = !TickerMode.valuesOf(context).enabled;
    if (isCovered) {
      // Not during this build: Riverpod forbids changing state while widgets build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _leaveSelection();
      });
    }
  }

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

  void _leaveSelection() {
    if (ref.read(songSelectionProvider).isActive) ref.read(songSelectionProvider.notifier).exit();
  }

  /// Back pops the current tab's pushed views first; at the tab root Android handles it. While
  /// selecting, Back leaves selection mode instead (the shell's PopScope), or first closes the
  /// More menu if it is open.
  Widget _tabNavigator(MainTab tab, {required bool isSelecting}) {
    // Flutter tells every PopScope of the route when Back is blocked, enabled or not; the
    // captured value keeps the other tabs, and this tab while selecting, from popping too.
    final handlesBack = tab == _currentTab && !isSelecting;
    return NavigatorPopHandler(
      enabled: handlesBack,
      onPopWithResult: (result) {
        if (handlesBack) _navigatorKeys[tab]!.currentState?.maybePop();
      },
      child: Navigator(
        key: _navigatorKeys[tab],
        observers: [_leaveSelectionObservers[tab]!],
        onGenerateRoute: (settings) => widget.tabRouteBuilder(
          settings,
          tab: tab,
          rootScrollController: _rootScrollControllers[tab]!,
        ),
      ),
    );
  }

  Widget _entrance(Widget child) {
    final isReduced = AppMotion.isReduced(context);
    final fade = isReduced
        ? _tabEntrance
        : CurvedAnimation(parent: _tabEntrance, curve: _fadeInterval);
    if (isReduced) return FadeTransition(opacity: fade, child: child);
    final rise = CurvedAnimation(parent: _tabEntrance, curve: AppMotion.soft.curve);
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
      if (previous == next) return;
      _leaveSelection();
      _tabEntrance.forward(from: 0);
    });
    ref.watch(currentTabProvider);
    final isSelecting = ref.watch(songSelectionProvider.select((state) => state.isActive));
    // Landscape: a navigation rail at the side replaces the bottom navigation, so the pages keep
    // the height for several rows (review R1-D08).
    final size = MediaQuery.sizeOf(context);
    final hasRail = size.width > size.height;
    final l10n = AppLocalizations.of(context);
    final tabs = Stack(
      fit: StackFit.expand,
      children: [
        _entrance(
          IndexedStack(
            index: _currentTab.index,
            children: [
              for (final tab in MainTab.values)
                TickerMode(
                  enabled: tab == _currentTab,
                  child: HeroControllerScope.none(
                    child: _tabNavigator(tab, isSelecting: isSelecting),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SelectionSlide(
            isShown: isSelecting,
            hiddenOffset: const Offset(0, -1),
            child: const SelectionTopBar(),
          ),
        ),
      ],
    );
    final scaffold = Scaffold(
      extendBody: true,
      body: tabs,
      bottomNavigationBar: _bottomBars(isSelecting: isSelecting, hasRail: hasRail),
    );
    return PopScope(
      canPop: !isSelecting,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || ref.read(selectionMenuProvider.notifier).closeIfOpen()) return;
        _leaveSelection();
      },
      child: hasRail
          // The rail sits outside the Scaffold, so snackbars and the mini player start right of
          // it instead of covering its items (review R2-F03).
          ? Row(
              children: [
                AppNavRail(
                  items: [for (final tab in MainTab.values) tab.navItem(l10n)],
                  selectedIndex: _currentTab.index,
                  onSelected: _onTabSelected,
                ),
                Expanded(child: scaffold),
              ],
            )
          : scaffold,
    );
  }

  /// The mini player and the nav bar; while selecting, the action bar slides up over them and
  /// they hide. Floating snackbars sit above whichever shows.
  /// With the landscape rail ([hasRail]) only the mini player shows here (the Scaffold is
  /// beside the rail).
  Widget _bottomBars({required bool isSelecting, required bool hasRail}) {
    final l10n = AppLocalizations.of(context);
    final miniPlayer = widget.miniPlayer;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Stack(
      fit: StackFit.passthrough,
      alignment: Alignment.bottomCenter,
      children: [
        Offstage(
          offstage: isSelecting,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (miniPlayer != null)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSizes.miniPlayerSideMargin,
                    0,
                    AppSizes.miniPlayerSideMargin,
                    AppSizes.miniPlayerGapAboveNav,
                  ),
                  child: miniPlayer,
                ),
              if (hasRail)
                SizedBox(height: bottomInset)
              else
                AppBottomNav(
                  items: [for (final tab in MainTab.values) tab.navItem(l10n)],
                  selectedIndex: _currentTab.index,
                  onSelected: _onTabSelected,
                ),
            ],
          ),
        ),
        SelectionSlide(
          isShown: isSelecting,
          hiddenOffset: const Offset(0, 1),
          child: SelectionActionBar(
            shellContext: context,
            tabNavigator: () => _navigatorKeys[_currentTab]!.currentState,
          ),
        ),
      ],
    );
  }
}
