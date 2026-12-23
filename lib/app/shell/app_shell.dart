import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/song_selection.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/app_nav_rail.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/tab_change.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../features/library_scan/library_scan_view_model.dart';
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

/// The main shell (spec §3): the three tabs, each with its own navigator for pushed views, the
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

  late final Map<MainTab, GlobalKey<NavigatorState>> _navigatorKeys = ref.read(
    tabNavigatorKeysProvider,
  );
  final Map<MainTab, ScrollController> _rootScrollControllers = {
    for (final tab in MainTab.values) tab: ScrollController(),
  };
  late final Map<MainTab, NavigatorObserver> _leaveSelectionObservers = {
    for (final tab in MainTab.values) tab: LeaveSelectionObserver(_leaveSelection),
  };
  final Map<MainTab, NavigatorObserver> _doubleTapObservers = {
    for (final tab in MainTab.values) tab: DoubleTapRouteObserver(),
  };

  /// Runs while the tab changes: the old page leaves, the new one comes in.
  late final AnimationController _tabChange = AnimationController(vsync: this, value: 1)
    ..addStatusListener((status) {
      if (status.isCompleted) setState(() => _leavingTab = null);
    });
  MainTab? _leavingTab;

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
    _tabChange.dispose();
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
        observers: [_leaveSelectionObservers[tab]!, _doubleTapObservers[tab]!],
        onGenerateRoute: (settings) => widget.tabRouteBuilder(
          settings,
          tab: tab,
          rootScrollController: _rootScrollControllers[tab]!,
        ),
      ),
    );
  }

  /// The pages of all tabs; only the current one shows, and the old one while it leaves.
  Widget _tabPages({required bool isSelecting}) {
    final current = _currentTab;
    final leaving = _leavingTab;
    return Stack(
      fit: StackFit.expand,
      children: [
        // The new page lies over the old one.
        for (final tab in [
          for (final tab in MainTab.values)
            if (tab != current) tab,
          current,
        ])
          Offstage(
            key: ValueKey(tab),
            offstage: tab != current && tab != leaving,
            child: TickerMode(
              enabled: tab == current,
              child: IgnorePointer(
                ignoring: tab != current,
                child: ExcludeFocus(
                  excluding: tab != current,
                  child: ExcludeSemantics(
                    excluding: tab != current,
                    child: TabChangePage(
                      animation: _tabChange,
                      isLeaving: tab != current,
                      child: HeroControllerScope.none(
                        child: _tabNavigator(tab, isSelecting: isSelecting),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _rescan(BuildContext context) {
    showAppSnackBar(context, message: AppLocalizations.of(context).topBarRescanStarted);
    return ref.read(libraryScanProvider.notifier).scan();
  }

  @override
  Widget build(BuildContext context) {
    // A seam (Playlists › "Go to your songs") may switch the tab too.
    ref.listen(currentTabProvider, (previous, next) {
      if (previous == next) return;
      _leaveSelection();
      _leavingTab = previous;
      _tabChange
        ..duration = TabChangeMotion.duration(context)
        ..forward(from: 0);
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
        _tabPages(isSelecting: isSelecting),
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
        if (!didPop) _leaveSelection();
      },
      child: AppTopBarHost(
        onRescan: _rescan,
        isCovered: isSelecting,
        child: GlassScope(
          // The rail sits outside the Scaffold, so snackbars and the mini player start right of
          // it instead of covering its items (review R2-F03).
          child: Row(
            children: [
              if (hasRail)
                AppNavRail(
                  labels: [for (final tab in MainTab.values) tab.label(l10n)],
                  selectedIndex: _currentTab.index,
                  onSelected: _onTabSelected,
                ),
              // The same widget when the phone turns: a new NavigatorPopHandler does not know that
              // a page is open, so Back would close the app.
              // A node of its own, or its pages hide the rail before them from a screen reader. Its
              // children too, or the mini player's button gets the size of the whole page.
              Expanded(
                key: const ValueKey('pages'),
                child: Semantics(container: true, explicitChildNodes: true, child: scaffold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The mini player and the nav bar; while selecting, the action bar slides up over them and
  /// they hide. Floating snackbars sit above whichever shows.
  /// With the landscape rail ([hasRail]) only the mini player shows here (the Scaffold is
  /// beside the rail).
  Widget _bottomBars({required bool isSelecting, required bool hasRail}) {
    final l10n = AppLocalizations.of(context);
    final miniPlayer = widget.miniPlayer;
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
                // In a builder of its own: the shell itself does not follow the bottom padding,
                // which changes on each frame of the keyboard's slide (rebuilding every tab).
                Builder(
                  builder: (context) => SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
                )
              else
                AppBottomNav(
                  labels: [for (final tab in MainTab.values) tab.label(l10n)],
                  selectedIndex: _currentTab.index,
                  onSelected: _onTabSelected,
                ),
            ],
          ),
        ),
        SelectionSlide(
          isShown: isSelecting,
          hiddenOffset: const Offset(0, 1),
          child: SelectionActionBar(shellContext: context),
        ),
      ],
    );
  }
}
