import 'package:flutter/material.dart';

import '../glass/glass.dart';
import '../l10n/app_localizations.dart';
import '../navigation/shell_routes.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../theme/dark_theme_of.dart';
import 'app_menu.dart';
import 'glass_top_buttons.dart';
import 'keeps_its_room.dart';
import 'overhang.dart';
import 'suzu_wordmark.dart';
import 'top_bar_done.dart';
import 'whole_words.dart';

/// Puts a list page in the frame it needs over the whole shell.
typedef FrameOverShell = Route<void> Function(MaterialPageRoute<void> page);

/// What the shell, or the frame of a list over it, does for the top bars of the pages inside it.
class AppTopBarHost extends InheritedWidget {
  const AppTopBarHost({
    super.key,
    this.onRescan,
    this.isCovered = false,
    this.frameOverShell,
    required super.child,
  });

  /// ⋮ › Rescan library.
  final ValueChanged<BuildContext>? onRescan;

  /// The selection bar, which is see-through, takes the top bar's place.
  final bool isCovered;

  /// Set over the whole shell, for the lists that a page there opens. That navigator has no Search,
  /// Stats or Settings, so the top bars have no buttons for them.
  final FrameOverShell? frameOverShell;

  static AppTopBarHost? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppTopBarHost>();

  @override
  bool updateShouldNotify(AppTopBarHost oldWidget) =>
      isCovered != oldWidget.isCovered ||
      onRescan != oldWidget.onRescan ||
      frameOverShell != oldWidget.frameOverShell;
}

/// A bar that floats over the top of a page, on a veil that fades out
/// [AppTopBar.veilOverhang] below it.
class TopBarVeil extends StatelessWidget {
  const TopBarVeil({super.key, required this.kind, required this.isShown, required this.child});

  final GlassKind kind;
  final bool isShown;
  final Widget child;

  @override
  Widget build(BuildContext context) => Overhang(
    bottom: AppTopBar.veilOverhang,
    child: GlassVeilPane(
      kind: kind,
      isShown: isShown,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppTopBar.veilOverhang),
        // A tap beside the buttons must not press the row under the bar.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: () {},
          child: child,
        ),
      ),
    ),
  );
}

/// Tells a Scaffold to take the bar at the height it has (it grows with the text).
class MeasuredTopBar extends StatelessWidget implements PreferredSizeWidget {
  const MeasuredTopBar({super.key, required this.child});

  final Widget child;

  /// Only the most it may take.
  @override
  Size get preferredSize => const Size.fromHeight(600);

  @override
  Widget build(BuildContext context) => child;
}

/// The buttons at the end of a top bar.
enum TopBarButtons {
  /// Home, Library and Playlists: Search, and ⋮ with the page's own choices, then Rescan library,
  /// Stats and Settings.
  main,

  /// A list: Search, and ⋮ with the list's own choices, if it has any.
  list,

  /// Search, Stats and Settings.
  none,
}

/// The top bar that floats over a page: 64 high under the status bar, with no fill at rest. Once
/// the page has scrolled, a veil fades in behind it and fades out 28 below it.
///
/// Without a back button it is a main tab's bar: the title (or Home's wordmark) always shows, at
/// 22, and is the page's heading. Pushed views have a back button and a 20 title that fades in once
/// their large title has scrolled away; with [hasFixedTitle] it always shows.
class AppTopBar extends StatelessWidget {
  const AppTopBar({
    super.key,
    this.title,
    this.showsWordmark = false,
    this.isTitleVisible = false,
    this.hasFixedTitle = false,
    this.isScrolled = false,
    this.isOverPicture = false,
    this.onBack,
    this.buttons = TopBarButtons.none,
    this.menuEntries = const [],
    this.header,
    this.done,
  });

  /// Ignored when [showsWordmark] (Home).
  final String? title;
  final bool showsWordmark;

  /// Pushed views only: their large title has scrolled away.
  final bool isTitleVisible;
  final bool hasFixedTitle;
  final bool isScrolled;

  /// The bar lies on a page's dark picture, so it takes the dark theme's colours. While the
  /// selection bar is in its place, the veil hides the picture instead.
  final bool isOverPicture;

  /// Null hides the back button (main tabs).
  final VoidCallback? onBack;
  final TopBarButtons buttons;

  /// The page's own choices, first in the ⋮ menu.
  final List<AppMenuEntry> menuEntries;

  /// A part that stays under the bar on the same veil (the Library tabs, the search box).
  final Widget? header;

  /// While set, this button is in the place of the buttons at the end.
  final TopBarDone? done;

  bool get _isTitleFixed => onBack == null || hasFixedTitle;

  /// How far the veil reaches past the bar.
  static const double veilOverhang = GlassVeil.fadeHeight - 16;

  static const double _sidePadding = 12;
  static const double _titleStartOnMainTab = 8;
  static const double _titleStartAfterBack = 14;
  static const double _titleEnd = 12;

  /// The title rises about 6 (a quarter of its 24 line) as it fades in.
  static const double _titleRiseFraction = 0.25;

  @override
  Widget build(BuildContext context) {
    final header = this.header;
    final isCovered = AppTopBarHost.maybeOf(context)?.isCovered ?? false;
    final statusBar = MediaQuery.paddingOf(context).top;
    final isDark = isOverPicture && !isCovered;
    // [context] keeps the page's own theme, for the menu.
    final bar = SizedBox(
      height: statusBar + AppSizes.topBarHeight,
      child: Padding(
        padding: EdgeInsets.only(top: statusBar),
        child: KeepsItsRoom(
          isVisible: !isCovered,
          child: Builder(builder: (barContext) => _items(context, barContext)),
        ),
      ),
    );
    final veil = TopBarVeil(
      kind: header == null ? GlassKind.topVeil : GlassKind.tabsVeil,
      isShown: isScrolled || (isOverPicture && isCovered),
      child: header == null
          ? bar
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                bar,
                MediaQuery.removePadding(context: context, removeTop: true, child: header),
              ],
            ),
    );
    // The Theme is always there, so the buttons keep their state when the colours change.
    return Theme(data: isDark ? darkThemeOf(context) : Theme.of(context), child: veil);
  }

  Widget _items(BuildContext context, BuildContext barContext) {
    final onBack = this.onBack;
    final endButtons = _endButtons(context);
    final items = Padding(
      padding: EdgeInsetsDirectional.only(
        start: onBack == null ? _sidePadding : _sidePadding - GlassTopButtons.touchMargin(1),
        end: endButtons.isEmpty
            ? _sidePadding
            : _sidePadding - GlassTopButtons.touchMargin(endButtons.length),
      ),
      child: Row(
        children: [
          if (onBack != null)
            GlassTopButtons(
              buttons: [
                TopButton(
                  icon: AppIcons.arrowBack,
                  tooltip: AppLocalizations.of(context).back,
                  onPressed: (_) => onBack(),
                ),
              ],
            ),
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                start: onBack == null
                    ? _titleStartOnMainTab
                    : _titleStartAfterBack - GlassTopButtons.touchMargin(1),
                end: _titleEnd,
              ),
              child: _title(barContext),
            ),
          ),
          if (endButtons.isNotEmpty)
            TopBarSwapped(
              isShown: done == null,
              child: GlassTopButtons(buttons: endButtons),
            ),
        ],
      ),
    );
    return Stack(
      fit: StackFit.passthrough,
      children: [
        items,
        PositionedDirectional(
          end: _sidePadding,
          top: 0,
          bottom: 0,
          child: TopBarDoneSlot(done: done),
        ),
      ],
    );
  }

  Widget _title(BuildContext context) {
    final isReduced = AppMotion.isReduced(context);
    final Widget title = showsWordmark
        ? Align(
            alignment: AlignmentDirectional.centerStart,
            child: SuzuWordmark(style: context.appText.wordmarkTopBar),
          )
        : WholeWords(
            // A pushed view's title may be a name.
            isOn: _isTitleFixed,
            child: Text(
              this.title ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (onBack == null ? context.appText.mainTabTitle : context.appText.topBarTitle)
                  .copyWith(color: context.colors.onSurface),
            ),
          );
    if (_isTitleFixed) return Semantics(header: true, child: title);
    return AnimatedOpacity(
      opacity: isTitleVisible ? 1 : 0,
      duration: AppMotion.reducedMotionFade,
      child: AnimatedSlide(
        offset: Offset(0, isTitleVisible || isReduced ? 0 : _titleRiseFraction),
        duration: AppMotion.standard.settleDuration,
        curve: AppMotion.standard.curve,
        child: ExcludeSemantics(excluding: !isTitleVisible, child: title),
      ),
    );
  }

  List<TopButton> _endButtons(BuildContext context) {
    if (buttons == TopBarButtons.none) return const [];
    final l10n = AppLocalizations.of(context);
    final isOverShell = _isOverShell(context);
    return [
      if (!isOverShell)
        TopButton(
          icon: AppIcons.search,
          tooltip: l10n.navSearch,
          onPressed: (_) => Navigator.of(context).pushNamed(ShellRoutes.search),
        ),
      if ((buttons == TopBarButtons.main && !isOverShell) || menuEntries.isNotEmpty)
        TopButton(
          icon: AppIcons.moreVert,
          tooltip: l10n.topBarMore,
          onPressed: (button) => showAppMenu(button, _menu(context)),
        ),
    ];
  }

  static bool _isOverShell(BuildContext context) =>
      AppTopBarHost.maybeOf(context)?.frameOverShell != null;

  List<AppMenuEntry> _menu(BuildContext context) {
    if (buttons != TopBarButtons.main || _isOverShell(context)) return menuEntries;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final onRescan = AppTopBarHost.maybeOf(context)?.onRescan;
    return [
      if (menuEntries.isNotEmpty) ...[...menuEntries, const AppMenuDivider()],
      if (onRescan != null)
        AppMenuItem(
          icon: AppIcons.sync,
          label: l10n.libraryScanRescan,
          onSelected: () => onRescan(navigator.context),
        ),
      AppMenuItem(
        icon: AppIcons.barChart,
        label: l10n.topBarMenuStats,
        onSelected: () => navigator.pushNamed(ShellRoutes.stats),
      ),
      AppMenuItem(
        icon: AppIcons.settings,
        label: l10n.topBarSettings,
        onSelected: () => navigator.pushNamed(ShellRoutes.settings),
      ),
    ];
  }
}
