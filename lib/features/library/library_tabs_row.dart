import 'package:flutter/material.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';

/// The Library tabs (design `.tabs`): 48 high words 8 from the side, with a drop behind the picked
/// one. They lie on the top bar's veil.
class LibraryTabsRow extends StatefulWidget {
  const LibraryTabsRow({
    super.key,
    required this.names,
    required this.pickedIndex,
    required this.onPicked,
  });

  final List<String> names;
  final int pickedIndex;
  final ValueChanged<int> onPicked;

  @override
  State<LibraryTabsRow> createState() => _LibraryTabsRowState();
}

class _LibraryTabsRowState extends State<LibraryTabsRow> {
  final Map<int, GlobalKey> _tabKeys = {};

  static const double _sideInset = AppSpacing.sm;
  static const double _tabHeight = 48;
  static const double _sidePadding = 16;
  static const double _minSidePadding = 4;

  /// The drop stays this far inside its tab, each side.
  static const double _dropInset = 2;
  static const double _textShare = 0.88;

  @override
  void didUpdateWidget(LibraryTabsRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pickedIndex == widget.pickedIndex) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPicked());
  }

  void _showPicked() {
    final tab = _tabKeys[widget.pickedIndex]?.currentContext;
    if (!mounted || tab == null) return;
    Scrollable.ensureVisible(
      tab,
      alignment: 0.5,
      duration: AppMotion.isReduced(context) ? Duration.zero : AppMotion.standard.settleDuration,
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!;
    final pickedStyle = style.copyWith(fontWeight: AppFontWeights.semiBoldPlus);
    return LayoutBuilder(
      builder: (context, constraints) {
        final padding = _fittingSidePadding(constraints.maxWidth - 2 * _sideInset, pickedStyle);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: _sideInset),
          child: GlassDropField(
            kind: GlassDropKind.libraryTabs,
            child: Row(
              children: [
                for (final (index, name) in widget.names.indexed)
                  _tab(index, name, padding, style, pickedStyle),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tab(int index, String name, double padding, TextStyle style, TextStyle pickedStyle) {
    final colors = context.colors;
    final isPicked = index == widget.pickedIndex;
    return Semantics(
      key: _tabKeys[index] ??= GlobalKey(),
      container: true,
      button: true,
      selected: isPicked,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: () => widget.onPicked(index),
        borderRadius: AppRadii.pillRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: _tabHeight,
            minWidth: AppSizes.minTouchTarget,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: _dropInset),
              child: GlassDropTarget(
                isPicked: isPicked,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: GlassDropSizes.tabHeight),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: padding - _dropInset),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        name,
                        maxLines: 1,
                        style: isPicked
                            ? pickedStyle.copyWith(color: colors.onSurface)
                            : style.copyWith(
                                fontWeight: FontWeight.w500,
                                color: Color.lerp(
                                  colors.onSurfaceVariant,
                                  colors.onSurface,
                                  _textShare,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The space each side of a name: the usual 16 when the tabs fit, less with large text so all
  /// five still fit and none is cut mid-word (review R2-G04), down to 4. When even 4 is not enough
  /// (200% text), the design's 16 again and the row scrolls, so the names never touch and the
  /// picked one's drop has room around it (bug hunt 2026-12-09).
  double _fittingSidePadding(double width, TextStyle style) {
    final textScaler = MediaQuery.textScalerOf(context);
    var textWidth = 0.0;
    for (final name in widget.names) {
      final painter = TextPainter(
        text: TextSpan(text: name, style: style),
        textDirection: Directionality.of(context),
        textScaler: textScaler,
      )..layout();
      textWidth += painter.width;
      painter.dispose();
    }
    final fitting = (width - textWidth) / (2 * widget.names.length);
    if (fitting < _minSidePadding) return _sidePadding;
    return fitting.clamp(_minSidePadding, _sidePadding).floorToDouble();
  }
}
