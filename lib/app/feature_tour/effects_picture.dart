import 'package:flutter/material.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/sound/sound_effect.dart';
import '../../shared/effects/effects_wording.dart';
import 'tour_picture_parts.dart';

/// Effect tiles, ready-made sounds and one of the user's own, and the row that saves a song file.
class EffectsPicture extends StatelessWidget {
  const EffectsPicture({super.key});

  static const double _width = 312;
  static const double _chipGap = 6;

  /// Three in a row. [from] and [to] are the filled part, as shares of the width: Stereo width fills
  /// from its middle, as in "EQ & FX".
  static const List<List<({SoundEffect effect, IconData icon, double from, double to})>> _tiles = [
    [
      (effect: SoundEffect.reverb, icon: AppIcons.spatialAudio, from: 0, to: 0.4),
      (effect: SoundEffect.delay, icon: AppIcons.animation, from: 0, to: 0),
      (effect: SoundEffect.eightD, icon: AppIcons.threeSixty, from: 0, to: 0.65),
    ],
    [
      (effect: SoundEffect.lofi, icon: AppIcons.radio, from: 0, to: 0),
      (effect: SoundEffect.lowerVocals, icon: AppIcons.voiceOverOff, from: 0, to: 0),
      (effect: SoundEffect.stereoWidth, icon: AppIcons.swapHoriz, from: 0.5, to: 0.8),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wording = EffectsWording(l10n);
    return TourPictureParts([
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _width),
        child: Column(
          spacing: AppSpacing.sm,
          children: [
            for (final row in _tiles)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    for (final tile in row)
                      Expanded(
                        child: _EffectTile(
                          icon: tile.icon,
                          name: wording.nameOf(tile.effect),
                          from: tile.from,
                          to: tile.to,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: _chipGap,
        runSpacing: _chipGap,
        children: [
          _SoundChip(wording.readyMadeName('slowed')),
          _SoundChip(wording.readyMadeName('nightcore')),
          _SoundChip(l10n.featureTourSampleSound, isOwn: true),
        ],
      ),
      const _SongFileRow(),
    ]);
  }
}

/// Prototype `.tr-tile`.
class _EffectTile extends StatelessWidget {
  const _EffectTile({required this.icon, required this.name, required this.from, required this.to});

  final IconData icon;
  final String name;
  final double from;
  final double to;

  static const double _minHeight = 76;
  static const double _padding = 10;
  static const double _iconSize = 22;
  static const double _nameSize = 12;
  static const double _nameLineHeight = 15;
  static const double _fillOpacity = 0.22;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isOn = to > from;
    final ink = isOn ? colors.onSecondaryContainer : colors.onSurface;
    final fill = colors.primary.withValues(alpha: _fillOpacity);
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: isOn ? colors.secondaryContainer : colors.surface,
        borderRadius: AppRadii.cardRadius,
      ),
      foregroundDecoration: isOn
          ? BoxDecoration(
              borderRadius: AppRadii.cardRadius,
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  fill.withValues(alpha: 0),
                  fill.withValues(alpha: 0),
                  fill,
                  fill,
                  fill.withValues(alpha: 0),
                  fill.withValues(alpha: 0),
                ],
                stops: [0, from, from, to, to, 1],
              ),
            )
          : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: _iconSize, color: ink),
          WholeWords(
            child: Text(
              name,
              style: context.appText.caption.copyWith(
                fontSize: _nameSize,
                height: _nameLineHeight / _nameSize,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The dashed row of the sheet "EQ & FX", smaller (prototype `.tr-file`): only a picture of it.
class _SongFileRow extends StatelessWidget {
  const _SongFileRow();

  static const double _minHeight = 44;
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 4);
  static const BorderRadius _corners = BorderRadius.all(Radius.circular(14));
  static const double _lineWidth = 1.5;
  static const double _lineOpacity = 0.4;
  static const double _iconSize = 20;
  static const double _textSize = 14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: _padding,
      decoration: ShapeDecoration(
        shape: DashedRoundedBorder(
          borderRadius: _corners,
          side: BorderSide(
            color: colors.onSurface.withValues(alpha: _lineOpacity),
            width: _lineWidth,
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          Icon(AppIcons.audioFile, size: _iconSize, color: colors.primary),
          Flexible(
            child: Text(
              AppLocalizations.of(context).songFileTitle,
              style: context.appText.rowTitle.copyWith(
                fontSize: _textSize,
                fontWeight: FontWeight.w600,
                color: colors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prototype `.tr-snd`.
class _SoundChip extends StatelessWidget {
  const _SoundChip(this.name, {this.isOwn = false});

  final String name;
  final bool isOwn;

  static const double _iconSize = 16;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = isOwn ? colors.onSecondaryContainer : colors.onSurface;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: isOwn ? colors.secondaryContainer : null,
        border: Border.all(color: isOwn ? Colors.transparent : colors.outlineVariant),
        borderRadius: AppRadii.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          if (isOwn) Icon(AppIcons.person, size: _iconSize, color: ink),
          Flexible(
            child: Text(name, style: context.appText.note.copyWith(color: ink)),
          ),
        ],
      ),
    );
  }
}
