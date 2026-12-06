import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/song_cover.dart';
import '../now_playing_text.dart';
import 'now_playing_style.dart';

/// A style's name: "Big cover", "Minimal".
String nowPlayingStyleName(AppLocalizations l10n, NowPlayingStyle style) =>
    l10n.nowPlayingStyleName(style.name);

/// Opens "Now playing style" (design `openStyleSheet`): the four styles as small drawings. A pick
/// closes the sheet; the page changes at once.
Future<void> showNowPlayingStyleSheet(BuildContext context, {CoverArt? cover}) =>
    showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext);
        return BottomSheetFrame(
          title: l10n.nowPlayingStylePickerTitle,
          subtitle: l10n.nowPlayingStylePickerSubtitle,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              _sheetSide,
              AppSpacing.xs,
              _sheetSide,
              AppSpacing.sm,
            ),
            child: NowPlayingStylePicker(
              cover: cover,
              gap: AppSpacing.md,
              onPicked: () => Navigator.of(sheetContext).pop(),
            ),
          ),
        );
      },
    );

/// `.stp-sheet { padding: 0 20px 8px }`.
const double _sheetSide = 20;

/// The four styles side by side, each a small live drawing over its name (design `.stp`).
class NowPlayingStylePicker extends ConsumerWidget {
  const NowPlayingStylePicker({super.key, this.cover, this.gap = AppSpacing.sm, this.onPicked});

  /// The playing song's cover for the drawings; null draws a plain tinted square.
  final CoverArt? cover;

  /// Between the options: 8 in Settings, 12 in the sheet.
  final double gap;

  /// After a pick (the sheet closes).
  final VoidCallback? onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(nowPlayingStyleProvider);
    final l10n = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, style) in NowPlayingStyle.values.indexed) ...[
          if (index > 0) SizedBox(width: gap),
          Expanded(
            child: _Option(
              style: style,
              name: nowPlayingStyleName(l10n, style),
              isPicked: style == picked,
              cover: cover,
              onTap: () {
                ref.read(nowPlayingStyleProvider.notifier).choose(style);
                onPicked?.call();
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.style,
    required this.name,
    required this.isPicked,
    required this.cover,
    required this.onTap,
  });

  final NowPlayingStyle style;
  final String name;
  final bool isPicked;
  final CoverArt? cover;
  final VoidCallback onTap;

  /// `.stp-opt`: radius 14, padding 4 0, gap 6.
  static const double _radius = 14;
  static const double _labelGap = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isPicked,
      button: true,
      label: name,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                _Drawing(style: style, isPicked: isPicked, cover: cover),
                const SizedBox(height: _labelGap),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: NowPlayingText.pickerLabel.copyWith(
                    color: isPicked ? colors.onSurface : colors.onSurfaceVariant,
                    fontWeight: isPicked ? AppFontWeights.semiBoldPlus : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small drawing of one style in the app's colours (design `drawing()`, `.stp-mini`, `.pv-*`).
class _Drawing extends StatelessWidget {
  const _Drawing({required this.style, required this.isPicked, required this.cover});

  final NowPlayingStyle style;
  final bool isPicked;
  final CoverArt? cover;

  static const double _radius = 10;
  static const double _coverRadius = 5;
  static const double _lineHeight = 4;
  static const double _bigLineHeight = 7;
  static const double _lyricLineHeight = 5;
  static const double _gap = 3;
  static const double _ring = 2;

  /// The blurred style's dark background and its light parts (`.stp-mini.pv-blur`).
  static const Color _blurBackground = Color(0xFF23262B);
  static const Color _blurLight = Color(0xFFF7F7F7);
  static const Color _blurMuted = Color(0xFFDDDDDD);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isBlur = style == NowPlayingStyle.blurredCover;
    final on = isBlur ? _blurLight : colors.onSurface;
    final muted = (isBlur ? _blurMuted : colors.onSurfaceVariant).withValues(alpha: 0.7);
    final accent = isBlur ? _blurLight : colors.primary;

    Widget line(
      double widthShare, {
      double height = _lineHeight,
      Color? color,
      double opacity = 1,
    }) => FractionallySizedBox(
      widthFactor: widthShare,
      alignment: AlignmentDirectional.centerStart,
      child: Opacity(
        opacity: opacity,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: color ?? on,
            borderRadius: BorderRadius.circular(height / 2),
          ),
        ),
      ),
    );

    Widget coverBox(double size) => cover == null
        ? Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(_coverRadius),
            ),
          )
        : SongCover(art: cover!, size: size, radius: _coverRadius);

    final seekAndControls = [
      const Spacer(),
      Container(
        height: 2,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(1),
          gradient: LinearGradient(
            colors: [
              accent,
              accent,
              colors.surfaceContainerHighest,
              colors.surfaceContainerHighest,
            ],
            stops: const [0, 0.34, 0.34, 1],
          ),
        ),
      ),
      const SizedBox(height: _gap),
      Center(
        child: Container(
          width: 14,
          height: 9,
          decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4)),
        ),
      ),
    ];

    return AspectRatio(
      aspectRatio: 9 / 16,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: isBlur ? _blurBackground : colors.surface,
          borderRadius: BorderRadius.circular(_radius),
          border: Border.all(color: isPicked ? colors.primary : colors.outline),
          boxShadow: isPicked ? [BoxShadow(color: colors.primary, spreadRadius: _ring)] : null,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final inner = constraints.maxWidth - 10;
            final body = Padding(
              padding: const EdgeInsets.fromLTRB(5, 6, 5, 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: switch (style) {
                  NowPlayingStyle.bigCover => [
                    coverBox(inner),
                    const SizedBox(height: _gap + 2),
                    line(0.78),
                    const SizedBox(height: _gap),
                    line(0.48, color: muted),
                    ...seekAndControls,
                  ],
                  NowPlayingStyle.blurredCover => [
                    const SizedBox(height: 4),
                    Center(child: coverBox(inner * 0.7)),
                    const SizedBox(height: _gap + 2),
                    line(0.78),
                    const SizedBox(height: _gap),
                    line(0.48, color: muted),
                    ...seekAndControls,
                  ],
                  NowPlayingStyle.minimal => [
                    const Spacer(flex: 3),
                    line(0.92, height: _bigLineHeight),
                    const SizedBox(height: _gap),
                    line(0.6, height: _bigLineHeight),
                    const SizedBox(height: _gap),
                    line(0.48, color: muted),
                    ...seekAndControls,
                  ],
                  NowPlayingStyle.lyricsFirst => [
                    for (final (share, isCurrent) in [
                      (0.88, false),
                      (0.88, true),
                      (0.62, false),
                      (0.88, false),
                    ]) ...[
                      const SizedBox(height: _gap + 2),
                      line(
                        share,
                        height: _lyricLineHeight,
                        color: isCurrent ? colors.primary : null,
                        opacity: isCurrent ? 1 : 0.3,
                      ),
                    ],
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.only(top: _gap),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: colors.outline)),
                      ),
                      child: Row(
                        children: [
                          coverBox(10),
                          const SizedBox(width: _gap),
                          Expanded(child: line(0.6, color: muted)),
                        ],
                      ),
                    ),
                    ...seekAndControls.skip(1),
                  ],
                },
              ),
            );
            if (!isBlur || cover == null) return body;
            return Stack(
              fit: StackFit.expand,
              children: [
                ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                  child: FittedBox(fit: BoxFit.cover, child: coverBox(inner)),
                ),
                ColoredBox(color: Colors.black.withValues(alpha: 0.5)),
                body,
              ],
            );
          },
        ),
      ),
    );
  }
}
