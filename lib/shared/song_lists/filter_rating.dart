import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../data/logic/song_filter.dart';
import 'filter_parts.dart';
import 'filter_words.dart';

/// "Rating" in Filter songs: five stars, where star 4 means "4 stars or more", and a line that
/// says so with the number of songs.
class FilterRatingPicker extends StatelessWidget {
  const FilterRatingPicker({
    super.key,
    required this.minStars,
    required this.counts,
    required this.onTapStar,
    required this.onClear,
  });

  /// The picked star; null is any rating.
  final int? minStars;
  final FilterCounts counts;
  final ValueChanged<int> onTapStar;
  final VoidCallback onClear;

  /// Pulls the stars out, so the first star's shape (not its 48 dp tap area) lines up with the
  /// text below it (design `.flt-rate .stars { margin: -4px 0 0 -9px }`).
  static const double _starsPull = 9;
  static const double _starsPullUp = 4;

  static const double _lineMinHeight = 40;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final picked = minStars;
    if (picked == null && !counts.hasRatedSongs) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetGroupLabel(l10n.libraryFilterRating),
          FilterChipWrap(note: l10n.libraryFilterRatingNone, children: const []),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetGroupLabel(l10n.libraryFilterRating, bottom: AppSpacing.sm - _starsPullUp),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: FilterSizes.side - _starsPull),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: l10n.libraryFilterRatingGroup,
            child: Wrap(
              children: [
                for (var stars = 1; stars <= filterMaxStars; stars++)
                  _Star(
                    label: starsOrMoreText(l10n, stars),
                    isFilled: picked != null && stars <= picked,
                    isPicked: stars == picked,
                    onPressed: () => onTapStar(stars),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            FilterSizes.side,
            0,
            FilterSizes.side,
            FilterSizes.blockBottom,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _lineMinHeight),
            child: Row(
              children: [
                Expanded(child: _line(context, l10n, picked)),
                if (picked != null)
                  FilterLink(label: l10n.libraryFilterRatingAny, onPressed: onClear),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// "Any rating", or "4 stars or more · 8 songs".
  Widget _line(BuildContext context, AppLocalizations l10n, int? picked) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: picked == null ? l10n.libraryFilterRatingAny : starsOrMoreText(l10n, picked),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        if (picked != null)
          TextSpan(text: l10n.libraryFilterRatingCount(counts.starCounts[picked] ?? 0)),
      ],
    ),
    style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: FilterSizes.lineTextSize),
  );
}

/// One star. It pops when it becomes the picked one (design `@keyframes pop`).
class _Star extends StatefulWidget {
  const _Star({
    required this.label,
    required this.isFilled,
    required this.isPicked,
    required this.onPressed,
  });

  final String label;
  final bool isFilled;
  final bool isPicked;
  final VoidCallback onPressed;

  @override
  State<_Star> createState() => _StarState();
}

class _StarState extends State<_Star> with SingleTickerProviderStateMixin {
  static const double _iconSize = 32;
  static const Duration _popDuration = Duration(milliseconds: 520);
  static const double _popScale = 1.35;

  /// Design `--spr-bouncy`, for each half of the keyframes.
  static const Curve _popCurve = Cubic(0.34, 1.4, 0.5, 1);

  /// The share of the pop, in percent, in which the star grows.
  static const double _growShare = 30;

  late final _pop = AnimationController(vsync: this, duration: _popDuration, value: 1);
  late final Animation<double> _scale = TweenSequence<double>([
    for (final (begin, end, share) in [
      (1.0, _popScale, _growShare),
      (_popScale, 1.0, 100 - _growShare),
    ])
      TweenSequenceItem(
        tween: Tween(begin: begin, end: end).chain(CurveTween(curve: _popCurve)),
        weight: share,
      ),
  ]).animate(_pop);

  @override
  void didUpdateWidget(_Star oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPicked && !oldWidget.isPicked && !AppMotion.isReduced(context)) {
      // After this frame: it also counts and filters the songs, and a pop that started with it
      // would be past its growing part (156 ms) at the next one.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pop.forward(from: 0);
      });
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: widget.onPressed,
    tooltip: widget.label,
    isSelected: widget.isPicked,
    icon: ScaleTransition(
      scale: _scale,
      child: Icon(
        AppIcons.star,
        size: _iconSize,
        fill: widget.isFilled ? 1 : 0,
        color: widget.isFilled ? context.colors.primary : context.colors.onSurfaceVariant,
      ),
    ),
  );
}
