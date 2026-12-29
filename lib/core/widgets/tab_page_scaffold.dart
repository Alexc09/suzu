import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../glass/glass.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_status_bar.dart';
import '../theme/app_theme.dart';
import 'app_menu.dart';
import 'app_top_bar.dart';
import 'list_scrollbar.dart';
import 'overhang.dart';
import 'route_opening_builder.dart';
import 'tab_change.dart';
import 'top_bar_done.dart';
import 'whole_words.dart';

export 'app_top_bar.dart' show TopBarButtons;
export 'top_bar_done.dart' show TopBarDone;

/// A picture that fills the top of a page, also behind the clock and the top bar, which take the
/// dark theme's colours while they lie on it.
@immutable
class TabPageHero {
  const TabPageHero({required this.height, required this.titleBottom, required this.child});

  /// How far the picture reaches down. [child] may be higher.
  final double height;

  /// Where the page's large name ends: the bar shows its title once this is under the bar.
  final double titleBottom;
  final Widget child;
}

/// The layout of a main tab or a pushed view inside the shell: a list that fills the screen, with
/// the top bar floating over it ([AppTopBar]). The back button shows whenever this view can be
/// popped. A main tab's title is always in the bar. A pushed view shows a [LargePageTitle] in
/// [slivers] and its bar title after 44 dp of scroll, unless [hasLargeTitle] is false: then its
/// title is always in the bar. The last item clears the mini player and the bottom bar (the shell
/// reports their height as bottom padding).
class TabPageScaffold extends StatefulWidget {
  const TabPageScaffold({
    super.key,
    required this.slivers,
    this.title,
    this.showsWordmark = false,
    this.hasLargeTitle = true,
    this.hasAppButtons = true,
    this.menuEntries = const [],
    this.header,
    this.hero,
    this.contentKey,
    this.scrollController,
    this.done,
    this.buildsAheadOnlyOnceOpen = false,
  });

  final String? title;

  /// Home: the top bar shows the small wordmark in place of a title.
  final bool showsWordmark;

  /// Pushed views only. False: [slivers] hold no [LargePageTitle].
  final bool hasLargeTitle;

  /// False on Search, Stats and Settings: no Search and no ⋮ in the top bar.
  final bool hasAppButtons;

  /// The page's own choices, first in the top bar's ⋮ menu. A pushed view without any has no ⋮.
  final List<AppMenuEntry> menuEntries;

  /// Stays under the top bar while the page scrolls (the Library tabs, the search box).
  final Widget? header;

  /// In place of a [LargePageTitle].
  final TabPageHero? hero;

  /// When this changes, the old content leaves and the new one comes in like a bottom tab
  /// (the Library tabs).
  final Object? contentKey;
  final List<Widget> slivers;

  /// Lets the shell scroll a tab back to the top when its nav item is tapped again.
  final ScrollController? scrollController;

  /// Takes the place of Search and ⋮ while the page is in a mode of its own.
  final TopBarDone? done;

  /// For a page whose rows come in while it still slides in: until it is there, only the rows on
  /// the screen are built, and the ones just below it after that.
  final bool buildsAheadOnlyOnceOpen;

  @override
  State<TabPageScaffold> createState() => _TabPageScaffoldState();
}

class _TabPageScaffoldState extends State<TabPageScaffold> with SingleTickerProviderStateMixin {
  bool _isScrolled = false;
  bool _isTitleVisible = false;
  bool _isBarOverHero = true;
  bool _isClockOverHero = true;

  /// How far from the bar's lower edge the name counts as gone, and how much of the bar and the
  /// clock the picture must still cover (design tonal-plhead.js `overHero`).
  static const double _titleGoneAboveBarEnd = 8;
  static const double _barCovered = 40;
  static const double _clockUncovered = 6;

  final GlobalKey _contentBoundary = GlobalKey();

  /// A picture of the content that leaves, as it was on the screen.
  ui.Image? _leaving;
  late final AnimationController _contentChange;

  @override
  void initState() {
    super.initState();
    _contentChange = AnimationController(vsync: this, value: 1)
      ..addStatusListener((status) {
        if (status.isCompleted) setState(_dropLeaving);
      });
  }

  @override
  void didUpdateWidget(TabPageScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.contentKey == widget.contentKey) return;
    _dropLeaving();
    _leaving = _pictureOfContent();
    _contentChange
      ..duration = TabChangeMotion.duration(context)
      ..forward(from: 0);
  }

  /// The content as it was last painted; null before it was painted.
  ui.Image? _pictureOfContent() {
    final boundary = _contentBoundary.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !boundary.hasSize) return null;
    // Debug builds refuse a picture while a part waits to be painted again.
    if (kDebugMode && boundary.debugNeedsPaint) return null;
    return boundary.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
  }

  void _dropLeaving() {
    _leaving?.dispose();
    _leaving = null;
  }

  @override
  void dispose() {
    _dropLeaving();
    _contentChange.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _follow(notification.metrics.pixels);
    }
    return false;
  }

  /// The list got shorter or longer without being scrolled.
  bool _onMetrics(ScrollMetricsNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _follow(notification.metrics.pixels);
    }
    return false;
  }

  void _follow(double offset) {
    final isScrolled = offset > AppSizes.topBarTintAfterScroll;
    final hero = widget.hero;
    final clock = MediaQuery.paddingOf(context).top;
    final isTitleVisible = hero == null
        ? offset > AppSizes.topBarTitleAfterScroll
        : hero.titleBottom - offset <= clock + AppSizes.topBarHeight - _titleGoneAboveBarEnd;
    final heroEnd = (hero?.height ?? 0) - offset;
    final isBarOverHero = heroEnd > clock + _barCovered;
    final isClockOverHero = heroEnd > clock - _clockUncovered;
    if (isScrolled == _isScrolled &&
        isTitleVisible == _isTitleVisible &&
        isBarOverHero == _isBarOverHero &&
        isClockOverHero == _isClockOverHero) {
      return;
    }
    setState(() {
      _isScrolled = isScrolled;
      _isTitleVisible = isTitleVisible;
      _isBarOverHero = isBarOverHero;
      _isClockOverHero = isClockOverHero;
    });
  }

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    // Asks this page's own route: a sheet open on top lets the navigator pop, but not the page.
    final isCovered = AppTopBarHost.maybeOf(context)?.isCovered ?? false;
    final canGoBack = ModalRoute.of(context)?.canPop ?? navigator.canPop();
    return Scaffold(
      backgroundColor: context.colors.surface,
      extendBodyBehindAppBar: true,
      // The shell's Scaffold makes room for the keyboard.
      resizeToAvoidBottomInset: false,
      appBar: MeasuredTopBar(
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: statusBarStyleOver(
            widget.hero != null && _isClockOverHero && !isCovered
                ? Brightness.dark
                : Theme.of(context).brightness,
          ),
          child: AppTopBar(
            isOverPicture: widget.hero != null && _isBarOverHero,
            title: widget.title,
            showsWordmark: widget.showsWordmark,
            isScrolled: _isScrolled,
            isTitleVisible: _isTitleVisible,
            hasFixedTitle: !widget.hasLargeTitle,
            onBack: canGoBack ? () => navigator.maybePop() : null,
            buttons: switch (widget.hasAppButtons) {
              false => TopBarButtons.none,
              true => canGoBack ? TopBarButtons.list : TopBarButtons.main,
            },
            menuEntries: widget.menuEntries,
            header: widget.header,
            done: widget.done,
          ),
        ),
      ),
      // Below the Scaffold, whose padding at the top is the height of the bar.
      body: Builder(builder: _content),
    );
  }

  Widget _content(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final slivers = [
      // Under a header the space stays, so a TabPagePinnedHeader stops below it.
      if (widget.hero case final hero?)
        SliverToBoxAdapter(child: hero.child)
      else if (widget.header != null)
        PinnedHeaderSliver(child: SizedBox(height: padding.top))
      else
        SliverToBoxAdapter(child: SizedBox(height: padding.top)),
      ...widget.slivers,
      SliverToBoxAdapter(child: SizedBox(height: padding.bottom + AppSizes.scrollEndGap)),
    ];
    CustomScrollView scrollView({ScrollCacheExtent? cache}) => CustomScrollView(
      controller: widget.scrollController,
      scrollCacheExtent: cache,
      slivers: slivers,
    );
    final list = RepaintBoundary(
      key: _contentBoundary,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: _onMetrics,
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: _TopBarTintScope(
              isScrolled: _isScrolled,
              barHeight: padding.top,
              child: widget.buildsAheadOnlyOnceOpen
                  ? RouteOpeningBuilder(
                      builder: (context, isOpening) =>
                          scrollView(cache: isOpening ? const ScrollCacheExtent.pixels(0) : null),
                    )
                  : scrollView(),
            ),
          ),
        ),
      ),
    );
    // Outside the picture of a tab that leaves.
    return ListScrollbar(
      padding: padding,
      child: widget.contentKey == null ? list : _changing(list, barHeight: padding.top),
    );
  }

  /// [list] over the content that leaves, under a bar of [barHeight].
  Widget _changing(Widget list, {required double barHeight}) {
    final leaving = _leaving;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The middle of what shows under the bar, not of the list.
        final middle = Alignment(0, barHeight / constraints.maxHeight);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (leaving != null)
              ExcludeSemantics(
                child: TabChangePage(
                  animation: _contentChange,
                  isLeaving: true,
                  alignment: middle,
                  child: RawImage(image: leaving, fit: BoxFit.fill),
                ),
              ),
            TabChangePage(
              animation: _contentChange,
              isLeaving: false,
              alignment: middle,
              child: list,
            ),
          ],
        );
      },
    );
  }
}

/// Tells a [TabPagePinnedHeader] whether the page has scrolled.
class _TopBarTintScope extends InheritedWidget {
  const _TopBarTintScope({required this.isScrolled, required this.barHeight, required super.child});

  final bool isScrolled;
  final double barHeight;

  static bool isScrolledOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TopBarTintScope>()?.isScrolled ?? false;

  @override
  bool updateShouldNotify(_TopBarTintScope oldWidget) => isScrolled != oldWidget.isScrolled;
}

/// How much of the list around [context] the bar of its [TabPageScaffold] covers at the top, the tabs in
/// it included; 0 on another page. For a look at one moment: it does not rebuild anything.
double topBarOverList(BuildContext context) =>
    context.getInheritedWidgetOfExactType<_TopBarTintScope>()?.barHeight ?? 0;

/// A part half-way down a [TabPageScaffold] with a header ("More styles") that scrolls with the
/// page until it reaches the header, then stays under it, on a veil of its own.
class TabPagePinnedHeader extends StatelessWidget {
  const TabPagePinnedHeader({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => PinnedHeaderSliver(
    child: Overhang(
      bottom: AppTopBar.veilOverhang,
      child: GlassVeilPane(
        isShown: _TopBarTintScope.isScrolledOf(context),
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppTopBar.veilOverhang),
          child: child,
        ),
      ),
    ),
  );
}

/// The large page title of a pushed view, under the top bar (Figtree 700 34/39, max 2 lines;
/// spec §1.3). Main tabs have none: their title is in the top bar.
class LargePageTitle extends StatelessWidget {
  const LargePageTitle(this.title, {super.key, this.subtitle});

  final String title;

  /// A muted 14/20 line under the title ("Smart playlist · Built from rules you set"): 6 under
  /// the title and 18 above the next part (design `.large-sub { margin: -14px 20px 18px }`).
  final String? subtitle;

  static const int _maxTitleLines = 2;
  static const double _titleBottom = 20;
  static const double _subtitleTop = 6;
  static const double _subtitleBottom = 18;
  static const double _subtitleSize = 14;
  static const double _subtitleLineHeight = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Whole at large text, like the title of a [PageScaffold].
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1;
    final titleText = Semantics(
      header: true,
      child: WholeWords(
        child: Text(
          title,
          maxLines: isLargeText ? null : _maxTitleLines,
          overflow: isLargeText ? null : TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(color: colors.onSurface),
        ),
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
