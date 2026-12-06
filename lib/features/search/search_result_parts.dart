import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// Where a placeholder sits inside a translated line, so matched words can be highlighted
/// after the line is put together: [format] is called with a marker in place of the value.
int placeholderOffset(String Function(String value) format) => format('\u0000').indexOf('\u0000');

/// "Showing results for **paper lanterns**" (design `.ss-fix`): the typed words as the best
/// result read them, after a typo fix.
class SearchFixedQueryLine extends StatelessWidget {
  const SearchFixedQueryLine({super.key, required this.words});

  final String words;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = AppLocalizations.of(context).searchShowingResultsFor(words);
    final at = placeholderOffset(AppLocalizations.of(context).searchShowingResultsFor);
    final style = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        AppSpacing.xs,
        AppSpacing.textSide,
        0,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _fixLineMinHeight),
        child: Row(
          children: [
            Icon(AppIcons.spellcheck, size: _fixIconSize, color: colors.onSurfaceVariant),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: style,
                  children: [
                    TextSpan(text: line.substring(0, at)),
                    TextSpan(
                      text: words,
                      style: TextStyle(
                        color: colors.onSurface,
                        fontWeight: AppFontWeights.semiBoldPlus,
                      ),
                    ),
                    TextSpan(text: line.substring(at + words.length)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const double _fixLineMinHeight = 36;
const double _fixIconSize = 18;

/// "Searching lyrics…" with a gentle shimmer (design `.ss-lyr-wait`); still under "Remove
/// animations".
class LyricsSearchingRow extends StatefulWidget {
  const LyricsSearchingRow({super.key});

  @override
  State<LyricsSearchingRow> createState() => _LyricsSearchingRowState();
}

class _LyricsSearchingRowState extends State<LyricsSearchingRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );

  static const double _dimOpacity = 0.55;
  static const double _barHeight = 8;
  static const double _shortBarFraction = 0.62;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReduced(context)) {
      _shimmer.stop();
      _shimmer.value = 1;
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget bar(double widthFactor) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: Container(
        height: _barHeight,
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(_barHeight / 2),
        ),
      ),
    );
    return _LyricsStatusRow(
      minHeight: _searchingRowMinHeight,
      child: FadeTransition(
        opacity: Tween<double>(begin: _dimOpacity, end: 1).animate(_shimmer),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppLocalizations.of(context).searchLyricsSearching,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: _shimmerGap),
            bar(1),
            const SizedBox(height: _shimmerGap),
            bar(_shortBarFraction),
          ],
        ),
      ),
    );
  }
}

/// "No lyrics on this phone match" (design `search-lyrics-none`).
class NoLyricsRow extends StatelessWidget {
  const NoLyricsRow({super.key});

  @override
  Widget build(BuildContext context) => _LyricsStatusRow(
    minHeight: _noneRowMinHeight,
    child: Text(
      AppLocalizations.of(context).searchLyricsNone,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium!.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}

/// "Searching lyrics…" is 64 high (design `.ss-lyr-wait`), "No lyrics…" 56 (`.lyr`).
const double _searchingRowMinHeight = 64;
const double _noneRowMinHeight = 56;
const double _shimmerGap = 7;

/// A `lyrics` icon and a muted 14 line, 20 from the sides.
class _LyricsStatusRow extends StatelessWidget {
  const _LyricsStatusRow({required this.minHeight, required this.child});

  final double minHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: minHeight),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide, vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(AppIcons.lyrics, color: context.colors.onSurfaceVariant),
          const SizedBox(width: 14),
          Expanded(child: child),
        ],
      ),
    ),
  );
}
