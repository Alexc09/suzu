import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/keeps_its_room.dart';
import '../../../data/music_map/map_kind.dart';
import '../map_kind_names.dart';
import '../walk/map_walk_view_model.dart';
import 'map_news_view_model.dart';

/// Under the town: [bar], or the card about the [newParts] in the bar's room until the user has
/// seen it and moved on. A card that needs more room than the bar gets it.
class MapNewsFoot extends ConsumerStatefulWidget {
  const MapNewsFoot({
    super.key,
    required this.newParts,
    required this.isInTown,
    required this.isSideways,
    required this.bar,
  });

  /// As in `MusicMap.newParts`.
  final List<MapKind> newParts;

  /// False while a neighbourhood is open or a walk is drawn.
  final bool isInTown;

  /// The bar then hangs at the top of a column.
  final bool isSideways;
  final Widget bar;

  @override
  ConsumerState<MapNewsFoot> createState() => _MapNewsFootState();
}

class _MapNewsFootState extends ConsumerState<MapNewsFoot> {
  final GlobalKey _card = GlobalKey();

  /// The stage's, which hides a part of the card's page while the town is high.
  ScrollPosition? _scroll;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll == _scroll) return;
    _scroll?.removeListener(_look);
    _scroll = scroll?..addListener(_look);
  }

  @override
  void didUpdateWidget(MapNewsFoot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isInTown && !widget.isInTown) _afterFrame(_moveOn);
  }

  @override
  void dispose() {
    _scroll?.removeListener(_look);
    super.dispose();
  }

  void _moveOn() => ref.read(mapNewsProvider.notifier).moveOn();

  /// No provider can change while the page is built.
  void _afterFrame(VoidCallback call) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) call();
  });

  /// Whether the user can see the card now: its middle is over the mini player and the tabs.
  void _look() {
    // A walk that is playing comes onto the map right after the first frame.
    if (!widget.isInTown || ref.read(shownMapWalkProvider) != null) return;
    final card = _card.currentContext?.findRenderObject();
    if (card is! RenderBox || !card.hasSize) return;
    final stage = _scroll?.context.notificationContext?.findRenderObject();
    if (stage is RenderBox) {
      final middle = card.localToGlobal(card.size.center(Offset.zero), ancestor: stage).dy;
      if (middle > stage.size.height - MediaQuery.paddingOf(context).bottom) return;
    }
    ref.read(mapNewsProvider.notifier).show(widget.newParts);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(shownMapWalkProvider, (_, walk) {
      if (walk != null) _moveOn();
    });
    final news = ref.watch(mapNewsProvider);
    final hasWalk = ref.watch(shownMapWalkProvider) != null;
    final isShown =
        widget.newParts.isNotEmpty && news != MapNews.over && widget.isInTown && !hasWalk;
    if (isShown && news == MapNews.waiting) _afterFrame(_look);
    return Stack(
      alignment: widget.isSideways ? Alignment.topCenter : Alignment.bottomCenter,
      children: [
        KeepsItsRoom(isVisible: !isShown, child: widget.bar),
        if (isShown)
          MapNewsCard(
            key: _card,
            parts: widget.newParts,
            onClose: () => ref.read(mapNewsProvider.notifier).close(widget.newParts),
          ),
      ],
    );
  }
}

/// "New in your town: J-pop and Trance", once, when styles first have a neighbourhood of their own
/// (design tonal-map.css `.mp-news`).
class MapNewsCard extends StatelessWidget {
  const MapNewsCard({super.key, required this.parts, required this.onClose});

  /// At least one, the biggest first.
  final List<MapKind> parts;
  final VoidCallback onClose;

  static const _radius = 20.0;
  static const _padding = EdgeInsetsDirectional.fromSTEB(12, 10, 6, 10);
  static const _badgeSize = 40.0;
  static const _badgeIconSize = 22.0;
  static const _gap = 12.0;
  static const _lineGap = 2.0;
  static const _buttonSize = Size(56, 44);

  /// From here on OK stands under the words: beside them, a long word would not fit in a line.
  static const _wrapsFromTextScale = 1.5;

  static String _names(AppLocalizations l10n, List<MapKind> parts) =>
      switch ([for (final part in parts) mapKindName(l10n, part)]) {
        [final only] => only,
        [final first, final second] => l10n.mapNewsTwo(first, second),
        [final first, final second, final third] => l10n.mapNewsThree(first, second, third),
        final names => l10n.mapNewsMore(names[0], names[1], names.length - 2),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isWrapped = MediaQuery.textScalerOf(context).scale(1) >= _wrapsFromTextScale;
    final button = TextButton(
      style: TextButton.styleFrom(minimumSize: _buttonSize),
      onPressed: onClose,
      child: Text(l10n.mapNewsOk),
    );
    final words = Row(
      children: [
        SizedBox.square(
          dimension: _badgeSize,
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: colors.primary),
            child: Icon(
              AppIcons.holidayVillage,
              size: _badgeIconSize,
              color: colors.onPrimary,
              fill: 1,
            ),
          ),
        ),
        const SizedBox(width: _gap),
        Expanded(
          // Read out by itself when it appears.
          child: MergeSemantics(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.mapNewsTitle(_names(l10n, parts)),
                    style: context.appText.mapHint.copyWith(color: colors.onSurface),
                  ),
                  const SizedBox(height: _lineGap),
                  Text(
                    l10n.mapNewsLine(parts.length),
                    style: context.appText.mapNote.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (!isWrapped) ...[const SizedBox(width: _gap), button],
      ],
    );
    return GlassPane(
      kind: GlassKind.undoCard,
      radius: _radius,
      child: Padding(
        padding: _padding,
        child: isWrapped
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [words, button],
              )
            : words,
      ),
    );
  }
}
