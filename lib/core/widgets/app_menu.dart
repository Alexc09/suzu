import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../glass/glass.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'app_menu_layout.dart';

/// A line of a menu: an [AppMenuItem] or an [AppMenuDivider].
sealed class AppMenuEntry {
  const AppMenuEntry();
}

/// One choice: 48 high, icon 20, 14/20 label.
class AppMenuItem extends AppMenuEntry {
  const AppMenuItem({required this.icon, required this.label, required this.onSelected});

  final IconData icon;
  final String label;
  final VoidCallback onSelected;
}

/// The thin line between a page's own choices and the app's.
class AppMenuDivider extends AppMenuEntry {
  const AppMenuDivider();
}

/// Opens the app's menu (design "Morph"): it grows out of the widget of [anchorContext], or out of
/// [spot] (in screen coordinates), and goes back into it. Every ⋮ and hold menu uses it. A tap
/// outside only closes it. Runs the picked choice's action.
///
/// It opens on the app's top navigator, like sheets, so it may lie over the bars. It has the app's
/// own colours, not a copy of the button's, so it follows a change to dark while it is open.
Future<void> showAppMenu(
  BuildContext anchorContext,
  List<AppMenuEntry> entries, {
  Rect? spot,
}) async {
  final navigator = Navigator.of(anchorContext, rootNavigator: true);
  final picked = await navigator.push(
    _AppMenuRoute(
      entries: entries,
      spot: spot ?? _screenBox(anchorContext, navigator),
      // Inside the shell this is the height of the mini player and the bottom bar.
      barsHeight: MediaQuery.paddingOf(anchorContext).bottom,
      barrierLabel: MaterialLocalizations.of(anchorContext).menuDismissLabel,
    ),
  );
  picked?.onSelected();
}

/// [showAppMenu] for the ⋮ at the end of the row of [rowContext] (a 48 box, 4 from the end).
Future<void> showRowMenu(BuildContext rowContext, List<AppMenuEntry> entries) {
  final row = _screenBox(rowContext, Navigator.of(rowContext, rootNavigator: true));
  const size = AppSizes.iconButton;
  final isLtr = Directionality.of(rowContext) == TextDirection.ltr;
  final left = isLtr ? row.right - AppSpacing.xs - size : row.left + AppSpacing.xs;
  return showAppMenu(
    rowContext,
    entries,
    spot: Rect.fromLTWH(left, row.center.dy - size / 2, size, size),
  );
}

Rect _screenBox(BuildContext context, NavigatorState navigator) {
  final box = context.findRenderObject()! as RenderBox;
  return box.localToGlobal(Offset.zero, ancestor: navigator.context.findRenderObject()) & box.size;
}

class _AppMenuRoute extends PopupRoute<AppMenuItem> {
  _AppMenuRoute({
    required this.entries,
    required this.spot,
    required this.barsHeight,
    required this.barrierLabel,
  });

  final List<AppMenuEntry> entries;
  final Rect spot;
  final double barsHeight;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  bool get _isReduced => AppMotion.isReduced(navigator!.context);

  @override
  Duration get transitionDuration => _isReduced ? AppMenuMotion.reducedIn : AppMenuMotion.grow;

  @override
  Duration get reverseTransitionDuration =>
      _isReduced ? AppMenuMotion.reducedOut : AppMenuMotion.close;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> _) =>
      _AppMenu(entries: entries, spot: spot, barsHeight: barsHeight, animation: animation);
}

/// The motion of the design's Morph menu.
abstract final class AppMenuMotion {
  static const Duration grow = Duration(milliseconds: 620);
  static const Duration close = Duration(milliseconds: 230);
  static const Duration reducedIn = Duration(milliseconds: 140);
  static const Duration reducedOut = Duration(milliseconds: 120);
  static const Duration itemIn = Duration(milliseconds: 260);
  static const Duration itemDelay = Duration(milliseconds: 60);
  static const Duration itemStep = Duration(milliseconds: 24);
  static const Duration itemOut = Duration(milliseconds: 90);
  static const Curve itemCurve = Cubic(0.2, 0.8, 0.2, 1);
  static const Curve closeCurve = Cubic(0.4, 0, 0.2, 1);
  static const double itemShift = 6;
  static const length = AppSpring(stiffness: 380, dampingRatio: 0.78, settleDuration: grow);
  static const width = AppSpring(stiffness: 250, dampingRatio: 0.80, settleDuration: grow);
}

class _AppMenu extends StatefulWidget {
  const _AppMenu({
    required this.entries,
    required this.spot,
    required this.barsHeight,
    required this.animation,
  });

  final List<AppMenuEntry> entries;
  final Rect spot;
  final double barsHeight;
  final Animation<double> animation;

  @override
  State<_AppMenu> createState() => _AppMenuState();
}

class _AppMenuState extends State<_AppMenu> {
  final MenuPlace _place = MenuPlace();
  late final Curve _length = AppMenuMotion.length.curve;
  late final Curve _width = AppMenuMotion.width.curve;

  /// How far it was open when it began to close, so closing half-way does not jump.
  double _closingFrom = 1;

  @override
  void initState() {
    super.initState();
    widget.animation.addStatusListener(_onStatus);
  }

  @override
  void dispose() {
    widget.animation.removeStatusListener(_onStatus);
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.reverse) _closingFrom = widget.animation.value;
  }

  bool get _isClosing => widget.animation.status == AnimationStatus.reverse;

  MenuGrowth _open(double value) => value >= 1
      ? MenuGrowth.full
      : MenuGrowth(length: _length.transform(value), width: _width.transform(value));

  MenuGrowth get _growth {
    final value = widget.animation.value;
    if (!_isClosing) return _open(value);
    if (_closingFrom == 0) return _open(0);
    final share = 1 - AppMenuMotion.closeCurve.transform(1 - value / _closingFrom);
    return _open(_closingFrom).scaled(share);
  }

  /// How far the choice at [index] has faded in.
  double _itemShown(int index) {
    final value = widget.animation.value;
    if (_isClosing) {
      final passed = AppMenuMotion.close * (_closingFrom - value);
      return (1 - passed.inMicroseconds / AppMenuMotion.itemOut.inMicroseconds).clamp(0, 1);
    }
    final passed =
        AppMenuMotion.grow * value - AppMenuMotion.itemDelay - AppMenuMotion.itemStep * index;
    return AppMenuMotion.itemCurve.transform(
      (passed.inMicroseconds / AppMenuMotion.itemIn.inMicroseconds).clamp(0, 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isReduced = AppMotion.isReduced(context);
    return AnimatedBuilder(
      animation: widget.animation,
      builder: (context, _) {
        final growth = isReduced ? MenuGrowth.full : _growth;
        final radius = growth.radius(widget.spot);
        final menu = MenuWindow(
          place: _place,
          growth: growth,
          spot: widget.spot,
          topInset: MediaQuery.paddingOf(context).top,
          barsHeight: widget.barsHeight,
          textDirection: Directionality.of(context),
          child: GlassPane(
            kind: GlassKind.menu,
            radius: radius,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              // Its own, inside the clip: a pressed first or last choice stays within the corners.
              child: Material(
                type: MaterialType.transparency,
                child: MenuHeldStill(place: _place, growth: growth, child: _choices(isReduced)),
              ),
            ),
          ),
        );
        return isReduced ? Opacity(opacity: widget.animation.value, child: menu) : menu;
      },
    );
  }

  Widget _choices(bool isReduced) {
    // They come from the side of the pressed spot.
    final isBelowSpot = _place.rest.top >= widget.spot.top;
    final shift = isBelowSpot ? -AppMenuMotion.itemShift : AppMenuMotion.itemShift;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      role: SemanticsRole.menu,
      child: IntrinsicWidth(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, entry) in widget.entries.indexed)
                if (isReduced)
                  _line(entry)
                else
                  Opacity(
                    opacity: _itemShown(index),
                    child: Transform.translate(
                      offset: Offset(0, _isClosing ? 0 : shift * (1 - _itemShown(index))),
                      child: _line(entry),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(AppMenuEntry entry) => switch (entry) {
    AppMenuDivider() => const _MenuDivider(),
    AppMenuItem() => AppMenuChoice(
      entry,
      onTap: () {
        // A second tap while it closes must not close the page under it.
        if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.of(context).pop(entry);
      },
    ),
  };
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  static const double _opacity = 0.7;
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: _gap),
    color: context.colors.outline.withValues(alpha: _opacity),
  );
}

/// A choice as it stands in an open menu.
class AppMenuChoice extends StatelessWidget {
  const AppMenuChoice(this.item, {super.key, required this.onTap});

  final AppMenuItem item;
  final VoidCallback onTap;

  static const double _iconSize = 20;

  /// Keeps two choices apart when both take two lines (large text). One line has more room anyway.
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        role: SemanticsRole.menuItem,
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
            child: Padding(
              padding: _padding,
              child: Row(
                children: [
                  Icon(item.icon, size: _iconSize, color: colors.onSurface),
                  const SizedBox(width: AppSpacing.md),
                  Flexible(
                    child: Text(
                      item.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
