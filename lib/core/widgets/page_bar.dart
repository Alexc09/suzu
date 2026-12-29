import 'package:flutter/material.dart';

import '../glass/glass.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'app_top_bar.dart';
import 'glass_top_buttons.dart';
import 'keeps_its_room.dart';
import 'list_scrollbar.dart';
import 'whole_words.dart';

/// The layout of a pushed page that is not a list of the shell (Playback, Sound, a mix, the Queue):
/// its content fills the screen, and a bar with Back, the title and [actions] floats over it.
///
/// The bar's height is the top padding of [body]'s `MediaQuery`. A [PageListView], a
/// [PageTopSpace] or a [PageStillContent] adds it; a list must also end clear of the bottom
/// padding, which is the gesture area, the shell's bars or [bottomBar].
class PageScaffold extends StatefulWidget {
  const PageScaffold({
    super.key,
    required this.title,
    this.actions = const [],
    this.backIcon = AppIcons.arrowBack,
    this.backTooltip,
    this.bottomBar,
    required this.body,
  });

  final String title;
  final List<Widget> actions;
  final IconData backIcon;

  /// Null says "Back".
  final String? backTooltip;

  /// Buttons that stay at the bottom, in a [PageBottomBar].
  final Widget? bottomBar;
  final Widget body;

  @override
  State<PageScaffold> createState() => _PageScaffoldState();
}

class _PageScaffoldState extends State<PageScaffold> {
  bool _isScrolled = false;

  bool _follow(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != Axis.vertical) return false;
    final isScrolled = metrics.pixels > AppSizes.topBarTintAfterScroll;
    if (isScrolled != _isScrolled) setState(() => _isScrolled = isScrolled);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: MeasuredTopBar(
        child: PageBar(
          title: widget.title,
          actions: widget.actions,
          backIcon: widget.backIcon,
          backTooltip: widget.backTooltip,
          isScrolled: _isScrolled,
        ),
      ),
      bottomNavigationBar: widget.bottomBar,
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) => _follow(notification.metrics, notification.depth),
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) => _follow(notification.metrics, notification.depth),
          child: widget.body,
        ),
      ),
    );
    // In the shell, its one picture of the page serves this bar too, and its messages float above
    // the mini player.
    if (AppTopBarHost.maybeOf(context) != null) return scaffold;
    final theme = Theme.of(context);
    return GlassScope(
      child: Theme(
        data: theme.copyWith(
          snackBarTheme: theme.snackBarTheme.copyWith(
            insetPadding: theme.snackBarTheme.insetPadding?.copyWith(
              bottom: AppSizes.snackbarGapAboveGestureArea,
            ),
          ),
        ),
        child: scaffold,
      ),
    );
  }
}

/// The bar of a [PageScaffold]: 64 high under the status bar, more when the title needs two lines.
/// It has no fill at rest; a veil fades in behind it once the page has scrolled.
class PageBar extends StatelessWidget {
  const PageBar({
    super.key,
    required this.title,
    this.actions = const [],
    this.backIcon = AppIcons.arrowBack,
    this.backTooltip,
    this.isScrolled = false,
  });

  final String title;
  final List<Widget> actions;
  final IconData backIcon;
  final String? backTooltip;
  final bool isScrolled;

  static const double _sidePadding = 12;

  /// Between the glass circle of Back and the title.
  static const double _titleStart = 12;

  static const int _maxTitleLines = 2;

  @override
  Widget build(BuildContext context) {
    final isCovered = AppTopBarHost.maybeOf(context)?.isCovered ?? false;
    final backMargin = GlassTopButtons.touchMargin(1);
    return TopBarVeil(
      kind: GlassKind.pageVeil,
      isShown: isScrolled,
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          top: MediaQuery.paddingOf(context).top,
          start: _sidePadding - backMargin,
          end: _sidePadding,
        ),
        child: KeepsItsRoom(
          isVisible: !isCovered,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.topBarHeight),
            child: Row(
              children: [
                GlassTopButtons(
                  buttons: [
                    TopButton(
                      icon: backIcon,
                      tooltip: backTooltip ?? AppLocalizations.of(context).back,
                      onPressed: (_) => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
                SizedBox(width: _titleStart - backMargin),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: WholeWords(
                      child: Text(
                        title,
                        // Whole at large text: the bar grows.
                        maxLines: MediaQuery.textScalerOf(context).scale(1) > 1
                            ? null
                            : _maxTitleLines,
                        overflow: MediaQuery.textScalerOf(context).scale(1) > 1
                            ? null
                            : TextOverflow.ellipsis,
                        style: context.appText.pageBarTitle.copyWith(
                          color: context.colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
                for (final action in actions) ...[
                  const SizedBox(width: AppSizes.topBarItemGap),
                  action,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The scrollbar of the scroll view that fills a [PageScaffold]: it stops at the bars.
class PageScrollbar extends StatelessWidget {
  const PageScrollbar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ListScrollbar(padding: MediaQuery.paddingOf(context), child: child);
}

/// The list of a [PageScaffold], from under the bar to [endGap] above whatever is at the bottom, with
/// a scrollbar.
class PageListView extends StatelessWidget {
  const PageListView({
    super.key,
    this.topGap = 0,
    this.endGap = AppSpacing.xl,
    required this.children,
  });

  final double topGap;
  final double endGap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return PageScrollbar(
      child: ListView(
        padding: EdgeInsets.only(top: padding.top + topGap, bottom: padding.bottom + endGap),
        children: children,
      ),
    );
  }
}

/// The `scrollPadding` of a text field on a [PageScaffold]: a page that makes room for the keyboard
/// stops the field under the bar, not behind it. [context] is one inside the page's body.
EdgeInsets pageFieldScrollPadding(BuildContext context) =>
    const EdgeInsets.all(_fieldScrollGap) + EdgeInsets.only(top: MediaQuery.paddingOf(context).top);

/// Flutter's own gap between a typed line and the edge.
const double _fieldScrollGap = 20;

/// The room under the bar, as the first part of a [PageScaffold]'s own scroll view.
class PageTopSpace extends StatelessWidget {
  const PageTopSpace({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(height: MediaQuery.paddingOf(context).top);
}

/// Content of a [PageScaffold] that is not a list (loading, empty, an error): between the bars.
class PageStillContent extends StatelessWidget {
  const PageStillContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
    child: child,
  );
}

/// Buttons that stay at the bottom of a [PageScaffold]. The page scrolls behind them and fades out
/// above them.
class PageBottomBar extends StatelessWidget {
  const PageBottomBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // The veil of the top bar, upside down.
      Positioned.fill(
        child: Transform.flip(
          flipY: true,
          child: const GlassVeilPane(
            kind: GlassKind.footVeil,
            isShown: true,
            child: SizedBox.expand(),
          ),
        ),
      ),
      Padding(
        padding: EdgeInsets.only(
          top: AppTopBar.veilOverhang,
          bottom: MediaQuery.paddingOf(context).bottom,
        ),
        // A tap beside the buttons must not press the row under the bar.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () {},
          child: child,
        ),
      ),
    ],
  );
}
