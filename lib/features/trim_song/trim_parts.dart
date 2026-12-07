import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/database/app_database.dart';
import '../../platform/artwork_cache.dart';
import 'trim_text.dart';

/// A pill button that grows with its words instead of cutting them off (`.tr-play .pill-btn`,
/// `.tr-actions .pill-btn`, `.tr-save`), in any of the page's colours.
class TrimButton extends StatelessWidget {
  const TrimButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.color,
    required this.textColor,
    this.leading,
    this.isOutlined = false,
    this.minHeight = AppSizes.pillButtonHeight,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
    this.gap = 8,
    this.disabledOpacity = 0.38,
  });

  final String label;

  /// Null turns the button off.
  final VoidCallback? onPressed;
  final Color color;
  final Color textColor;

  /// An icon or a [TrimSpinner].
  final Widget? leading;
  final bool isOutlined;
  final double minHeight;
  final EdgeInsets padding;
  final double gap;
  final double disabledOpacity;

  static const double iconSize = 20;

  @override
  Widget build(BuildContext context) {
    final first = leading;
    return Opacity(
      opacity: onPressed == null ? disabledOpacity : 1,
      child: FilledButton(
        onPressed: onPressed,
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size(0, minHeight)),
          tapTargetSize: minHeight < AppSizes.minTouchTarget
              ? MaterialTapTargetSize.padded
              : MaterialTapTargetSize.shrinkWrap,
          padding: WidgetStatePropertyAll(padding),
          backgroundColor: WidgetStatePropertyAll(color),
          foregroundColor: WidgetStatePropertyAll(textColor),
          iconColor: WidgetStatePropertyAll(textColor),
          elevation: const WidgetStatePropertyAll(0),
          side: WidgetStatePropertyAll(
            isOutlined ? BorderSide(color: context.colors.outline) : BorderSide.none,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (first != null) ...[first, SizedBox(width: gap)],
            Flexible(child: Text(label, textAlign: TextAlign.center)),
          ],
        ),
      ),
    );
  }
}

/// A turning ring with a gap (`.tr-spin`): 16, line 2. It stands still under reduced motion.
class TrimSpinner extends StatefulWidget {
  const TrimSpinner({super.key, required this.color});

  final Color color;

  @override
  State<TrimSpinner> createState() => _TrimSpinnerState();
}

class _TrimSpinnerState extends State<TrimSpinner> with SingleTickerProviderStateMixin {
  static const double _size = 16;
  static const double _line = 2;
  static const double _shownShare = 0.75;

  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppMotion.isReduced(context) ? _turn.stop() : _turn.repeat();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RotationTransition(
      turns: _turn,
      child: Padding(
        padding: const EdgeInsets.all(_line / 2),
        child: SizedBox.square(
          dimension: _size - _line,
          child: CircularProgressIndicator(
            value: _shownShare,
            strokeWidth: _line,
            color: widget.color,
            backgroundColor: Colors.transparent,
          ),
        ),
      ),
    ),
  );
}

/// The song: cover, title and "Artist · 3:16 · MP3".
class TrimSongHead extends ConsumerWidget {
  const TrimSongHead({
    super.key,
    required this.song,
    required this.fileType,
    required this.isLandscape,
  });

  final Song song;

  /// Null until the file was looked at.
  final String? fileType;
  final bool isLandscape;

  static const double _landscapeCover = 40;
  static const double _gap = 14;
  static const double _lineGap = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final coverSize = isLandscape ? _landscapeCover : AppSizes.rowCover;
    // Asked for at the portrait size, so a rotation shows the same picture at once.
    final sizePx = (AppSizes.rowCover * MediaQuery.devicePixelRatioOf(context)).round();
    final artwork = ref
        .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: sizePx)))
        .value;
    final type = fileType;
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    final length = formatSongDuration(Duration(milliseconds: song.durationMs));
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        isLandscape ? 0 : AppSpacing.xs,
        AppSpacing.textSide,
        0,
      ),
      child: Row(
        children: [
          SongCover(
            art: CoverArt(seedKey: '${song.id}', title: song.title, artworkBytes: artwork),
            size: coverSize,
            radius: isLandscape ? AppRadii.smallCover : AppRadii.cover,
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TrimText.songTitle.copyWith(color: colors.onSurface),
                ),
                if (!isLandscape) const SizedBox(height: _lineGap),
                if (type != null)
                  Text(
                    l10n.trimSongFacts(artist, length, type.toUpperCase()),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium!.copyWith(color: colors.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Text whose lines are about equally long (CSS `text-wrap: balance`): as narrow as it can be
/// without needing one more line.
class BalancedText extends StatelessWidget {
  const BalancedText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  static const double _precision = 1;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: constraints.maxWidth);
      final height = painter.height;
      var tooNarrow = 0.0;
      var wideEnough = constraints.maxWidth;
      while (wideEnough - tooNarrow > _precision) {
        final width = (tooNarrow + wideEnough) / 2;
        painter.layout(maxWidth: width);
        final fits = painter.height <= height && painter.minIntrinsicWidth <= width;
        fits ? wideEnough = width : tooNarrow = width;
      }
      painter.dispose();
      return Align(
        alignment: AlignmentDirectional.centerStart,
        heightFactor: 1,
        child: SizedBox(
          width: wideEnough,
          child: Text(text, style: style),
        ),
      );
    },
  );
}

/// Instead of the waveform: why the song can't be trimmed (`.tr-state`).
class TrimMessage extends StatelessWidget {
  const TrimMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.isProblem,
    required this.isLandscape,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;

  /// A red icon.
  final bool isProblem;
  final bool isLandscape;
  final Widget? action;

  static const double _iconSize = 40;
  static const double _side = 32;

  /// 30 (landscape 60) characters of the body text.
  static const double _bodyWidth = 237;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final button = action;
    final widestBody = MediaQuery.textScalerOf(context).scale(_bodyWidth);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: isLandscape
            ? const EdgeInsets.symmetric(horizontal: _side, vertical: 12)
            : const EdgeInsets.fromLTRB(_side, 40, _side, 48),
        child: Column(
          children: [
            Icon(icon, size: _iconSize, color: isProblem ? colors.error : colors.primary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.appText.emptyStateTitle.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isLandscape ? 2 * widestBody : widestBody),
              child: Text(
                body,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium!.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
            if (button != null) ...[const SizedBox(height: 20), button],
          ],
        ),
      ),
    );
  }
}
