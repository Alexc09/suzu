import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../data/song_note_providers.dart';
import 'card_snap_physics.dart';
import 'memories_page_card.dart';
import 'memories_photos.dart' show textScaleOf;
import 'memories_view_model.dart';

/// The pages of Memories side by side, one step per swipe, with a dot for each below. Only the
/// pages in sight and one on each side are loaded.
class MemoriesAlbum extends StatefulWidget {
  const MemoriesAlbum({super.key, required this.overview, this.onNote});

  final MemoriesOverview overview;
  final ValueChanged<NoteOnSong>? onNote;

  @override
  State<MemoriesAlbum> createState() => _MemoriesAlbumState();
}

class _MemoriesAlbumState extends State<MemoriesAlbum> {
  static const double _gap = 12;

  /// The gap, the margin before the page and the 24 of the next page.
  static const double _besidePage = 52;
  static const double _widestPage = 400;
  static const double _tiltDegrees = 2;

  static double _stepIn(double viewWidth) => math.min(viewWidth - _besidePage, _widestPage) + _gap;

  final ScrollController _scroll = ScrollController();
  final GlobalKey _rowKey = GlobalKey();

  /// By its period, not its index: a new month comes in front of it.
  late MemoryPeriod _open = widget.overview.periods.first;

  /// Where the row was laid out last. A change moves the scroll position before the next layout.
  ({double step, int index, double viewWidth, double textScale})? _place;

  /// The highest the row has been: a page that is dropped must not make it lower.
  double _tallest = 0;

  List<MemoryPeriod> get _periods => widget.overview.periods;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double _end(double step, double viewWidth) =>
      math.max(0, 2 * AppSpacing.listSide + _periods.length * step - _gap - viewWidth);

  void _scrolled(double step, double viewWidth) {
    final pixels = _scroll.position.pixels;
    final last = _periods.length - 1;
    final isAtEnd = _end(step, viewWidth) > 0 && pixels >= _end(step, viewWidth) - 2;
    final index = isAtEnd ? last : (pixels / step).round().clamp(0, last);
    if (_periods[index] == _open) return;
    setState(() {
      _tallest = math.max(_tallest, _rowKey.currentContext?.size?.height ?? 0);
      _open = _periods[index];
      _place = (step: step, index: index, viewWidth: viewWidth, textScale: _place!.textScale);
    });
  }

  /// Keeps the open page in place when pages come in front of it or the screen turns.
  void _follow(double step, int index, double viewWidth, double textScale) {
    final before = _place;
    _place = (step: step, index: index, viewWidth: viewWidth, textScale: textScale);
    if (before == null || before == _place) return;
    if (before.viewWidth != viewWidth || before.textScale != textScale) _tallest = 0;
    if (_scroll.hasClients && (before.step != step || before.index != index)) {
      _scroll.position.correctPixels(math.min(index * step, _end(step, viewWidth)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textScale = textScaleOf(context);
    var index = _periods.indexOf(_open);
    if (index < 0) {
      // The weeks became months.
      index = 0;
      _open = _periods.first;
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewWidth = constraints.maxWidth;
        final step = _stepIn(viewWidth);
        final width = step - _gap;
        _follow(step, index, viewWidth, textScale);
        // On a wide screen several pages are in sight. At the end of the row the first of them
        // lies before the open one.
        final pixels = math.min(index * step, _end(step, viewWidth));
        final firstInSight = ((pixels - AppSpacing.listSide + _gap) / step).floor();
        final lastInSight = ((pixels + viewWidth - AppSpacing.listSide) / step).ceil() - 1;
        final firstLoaded = math.min(index - 1, firstInSight);
        final lastLoaded = math.max(index + 1, lastInSight);
        return Column(
          // Also a single page begins at the margin.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: _open.span == MemorySpan.week ? l10n.memoriesWeeks : l10n.memoriesMonths,
              child: NotificationListener<ScrollUpdateNotification>(
                onNotification: (_) {
                  _scrolled(step, viewWidth);
                  return false;
                },
                child: SingleChildScrollView(
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  physics: const CardSnapPhysics(stepIn: _stepIn),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.listSide,
                    0,
                    AppSpacing.listSide,
                    4,
                  ),
                  child: ConstrainedBox(
                    key: _rowKey,
                    constraints: BoxConstraints(minHeight: _tallest),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: _gap,
                        children: [
                          for (final (i, period) in _periods.indexed)
                            if (i >= firstLoaded && i <= lastLoaded)
                              MemoryPageCard(
                                key: ValueKey(period),
                                period: period,
                                overview: widget.overview,
                                width: width,
                                tiltDegrees: i.isEven ? -_tiltDegrees : _tiltDegrees,
                                onNote: widget.onNote,
                              )
                            else
                              SizedBox(key: ValueKey(period), width: width),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _Dots(
              count: _periods.length,
              current: index,
              room: viewWidth - 2 * AppSpacing.listSide,
            ),
          ],
        );
      },
    );
  }
}

/// `.mm-dots`. With more pages than fit, a window around the open one.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current, required this.room});

  final int count;
  final int current;
  final double room;

  static const double _dot = 6;
  static const double _currentWidth = 16;
  static const double _gap = 6;

  /// The last dot on a side where more pages are.
  static const double _moreDot = 4;
  static const Duration _change = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final fitting = ((room - _currentWidth + _dot + _gap) / (_dot + _gap)).floor();
    final shown = math.max(1, math.min(count, fitting));
    final first = (current - shown ~/ 2).clamp(0, count - shown);
    final colors = context.colors;
    double sizeOf(int i) {
      final hidesMore = (i == first && first > 0) || (i == first + shown - 1 && i < count - 1);
      return hidesMore ? _moreDot : _dot;
    }

    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: _gap,
          children: [
            for (var i = first; i < first + shown; i++)
              AnimatedContainer(
                key: ValueKey(i),
                duration: AppMotion.isReduced(context) ? Duration.zero : _change,
                width: i == current ? _currentWidth : sizeOf(i),
                height: i == current ? _dot : sizeOf(i),
                decoration: BoxDecoration(
                  color: i == current ? colors.primary : colors.outlineVariant,
                  borderRadius: BorderRadius.circular(_dot / 2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
