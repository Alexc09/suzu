import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../data/database/enums.dart';
import '../../data/repositories/favourites_repository.dart'
    show maxStars, minStars;
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';
import 'song_tags.dart';
import 'song_tags_wording.dart';

/// Opens Song info for [songId] (spec §4.11).
Future<void> showSongInfoSheet(BuildContext context, int songId) =>
    showAppBottomSheet<void>(
      context: context,
      builder: (_) => SongInfoSheet(songId: songId),
    );

/// Song info (spec §4.11): rating, the AI tags read-only with the honesty rules, and the file.
/// Each tag row's "Wrong?" (or "Change" once fixed) opens the tag-fix sheet through the host.
class SongInfoSheet extends ConsumerWidget {
  const SongInfoSheet({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final details = ref.watch(nowPlayingSongProvider(songId)).value;
    if (details == null) {
      return BottomSheetFrame(
        title: l10n.nowPlayingSongInfo,
        child: const ListSkeleton(rowCount: 3),
      );
    }
    final song = details.song;
    final artist = song.artist.trim().isEmpty
        ? l10n.unknownArtist
        : song.artist;
    final tags = details.tags;
    final isAiOn = ref.watch(aiEnabledProvider);
    final note = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    return BottomSheetFrame(
      title: l10n.nowPlayingSongInfo,
      subtitle: l10n.nowPlayingSongInfoSubtitle(song.title, artist),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _RatingBlock(songId: songId),
            if (isAiOn) ...[
              const SizedBox(height: AppSpacing.md),
              if (tags == null)
                _InfoBlock(
                  rows: [
                    _InfoRow(
                      icon: AppIcons.autoAwesome,
                      label: l10n.nowPlayingTagsLabel,
                      value: l10n.nowPlayingNotAnalysed,
                    ),
                  ],
                )
              else ...[
                _InfoBlock(
                  rows: _tagRows(
                    l10n,
                    tags,
                    (field) => ref
                        .read(nowPlayingHostProvider)
                        .openWrongTag(context, songId, field),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xs,
                    AppSpacing.sm,
                    AppSpacing.xs,
                    0,
                  ),
                  child: Text(
                    '${l10n.nowPlayingTagsNote} ${l10n.appSongInfoFixTip}',
                    style: note,
                  ),
                ),
              ],
            ],
            const SizedBox(height: AppSpacing.md),
            _InfoBlock(
              rows: [
                _InfoRow(
                  icon: AppIcons.description,
                  label: l10n.nowPlayingFile,
                  value: '${song.relativePath}${song.fileName}',
                ),
                _InfoRow(
                  icon: AppIcons.schedule,
                  label: l10n.nowPlayingLength,
                  value: formatSongDuration(
                    Duration(milliseconds: song.durationMs),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _tagRows(
    AppLocalizations l10n,
    SongTags tags,
    void Function(LabelField field) onWrong,
  ) {
    final tempo = tags.tempoValue(l10n);
    final key = tags.musicalKey;
    return [
      _InfoRow(
        icon: AppIcons.graphicEq,
        label: l10n.nowPlayingStyleLabel,
        value: tags.styleValue(l10n),
        hint: tags.styleHint(l10n),
        isHintStrong: tags.styleConfidence == StyleConfidence.sure,
        isFixed: tags.styleConfidence == StyleConfidence.fixedByYou,
        onWrong: () => onWrong(LabelField.style),
      ),
      _InfoRow(
        icon: AppIcons.mic,
        label: l10n.nowPlayingVoiceLabel,
        value: tags.voiceValue(l10n),
        isFixed: tags.isVocalsFixed,
        onWrong: () => onWrong(LabelField.vocals),
      ),
      _InfoRow(
        icon: AppIcons.translate,
        label: l10n.nowPlayingLanguageLabel,
        value: tags.languageValue(l10n),
        hint: tags.languageHint(l10n),
        isFixed: tags.isLanguageFixed,
        onWrong: () => onWrong(LabelField.language),
      ),
      if (tempo != null)
        _InfoRow(
          icon: AppIcons.speed,
          label: l10n.nowPlayingTempoLabel,
          value: tempo,
          onWrong: () => onWrong(LabelField.bpm),
        ),
      if (key != null)
        _InfoRow(
          icon: AppIcons.musicNote,
          label: l10n.nowPlayingKeyLabel,
          value: l10n.nowPlayingKey(key),
          onWrong: () => onWrong(LabelField.key),
        ),
      _InfoRow(
        icon: AppIcons.mood,
        label: l10n.nowPlayingMoodLabel,
        value: tags.moodValue(l10n),
        onWrong: () => onWrong(LabelField.mood),
      ),
      _EnergyRow(tags: tags),
    ];
  }
}

class _RatingBlock extends ConsumerWidget {
  const _RatingBlock({required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final rating = ref.watch(songRatingProvider(songId)).value;
    return _Block(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                AppIcons.starRate,
                size: _rowIconSize,
                color: colors.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                l10n.nowPlayingRatingLabel,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          Wrap(
            children: [
              for (var stars = minStars; stars <= maxStars; stars++)
                IconButton(
                  onPressed: () => ref
                      .read(songRatingProvider(songId).notifier)
                      .tapStar(stars),
                  tooltip: l10n.nowPlayingRateStars(stars),
                  isSelected: rating != null && stars <= rating,
                  icon: Icon(
                    AppIcons.star,
                    size: _starIconSize,
                    fill: rating != null && stars <= rating ? 1 : 0,
                    color: rating != null && stars <= rating
                        ? colors.primary
                        : colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          Text(
            rating == null
                ? l10n.nowPlayingRatingNote
                : l10n.nowPlayingRatingNoteRated,
            style: context.appText.note.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rows inside a `surface` block on the sheet (spec §2 "Info block").
class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => _Block(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0)
            Divider(
              height: AppSpacing.xl,
              color: context.colors.outlineVariant,
            ),
          rows[i],
        ],
      ],
    ),
  );
}

class _Block extends StatelessWidget {
  const _Block({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: AppRadii.cardRadius,
    ),
    child: Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: child),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.hint,
    this.isHintStrong = false,
    this.isFixed = false,
    this.onWrong,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? hint;
  final bool isHintStrong;
  final bool isFixed;

  /// "Wrong?" (or "Change" on a fixed row); null hides the button.
  final VoidCallback? onWrong;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: _rowIconSize, color: colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  style: textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurface,
                  ),
                ),
                if (hint != null || isFixed) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      if (isFixed) _FixedMark(label: l10n.nowPlayingFixedByYou),
                      if (hint != null)
                        _HintBadge(text: hint!, isStrong: isHintStrong),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (onWrong != null)
            TextButton(
              onPressed: onWrong,
              child: Text(
                isFixed ? l10n.appSongInfoChange : l10n.appSongInfoWrong,
              ),
            ),
        ],
      ),
    );
  }
}

/// Hint badges and the "Fixed by you" mark have radius 6 (spec §2).
const double _badgeCorner = 6;
const BorderRadius _badgeRadius = BorderRadius.all(
  Radius.circular(_badgeCorner),
);

/// Info block rows: icon 22 (spec §2 "Info block"); stars are 30 (spec §2 "Star rating").
const double _rowIconSize = 22;
const double _starIconSize = 30;

/// Spec §2 "Hint badge": strong is filled, weak has a dashed border and muted text.
class _HintBadge extends StatelessWidget {
  const _HintBadge({required this.text, required this.isStrong});

  final String text;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: isStrong
              ? colors.onSecondaryContainer
              : colors.onSurfaceVariant,
        ),
      ),
    );
    if (!isStrong) {
      return CustomPaint(
        painter: DashedBorderPainter(
          color: colors.outlineVariant,
          radius: _badgeCorner,
        ),
        child: label,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: _badgeRadius,
      ),
      child: label,
    );
  }
}

/// Spec §2 "Fixed by you" mark.
class _FixedMark extends StatelessWidget {
  const _FixedMark({required this.label});

  /// Spec §2: 24 high, radius 6.
  static const double _height = 24;

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _height),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: _badgeRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.done, size: 14, color: colors.onPrimary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: colors.onPrimary),
          ),
        ],
      ),
    );
  }
}

/// Spec §2 "Energy scale": a gradient track with a ringed dot, ends "Calm" and "Energetic".
class _EnergyRow extends StatelessWidget {
  const _EnergyRow({required this.tags});

  final SongTags tags;

  static const double _trackHeight = 8;
  static const double _dotSize = 18;
  static const double _minPosition = 0.03;
  static const double _maxPosition = 0.97;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final position = tags.energyPosition.clamp(_minPosition, _maxPosition);
    return Semantics(
      label: l10n.nowPlayingEnergyLabel,
      value: tags.energyValue(l10n),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            AppIcons.bolt,
            size: _rowIconSize,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.nowPlayingEnergyLabel,
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  height: _dotSize,
                  child: LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: _trackHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(_trackHeight),
                            gradient: LinearGradient(
                              colors: [
                                colors.secondaryContainer,
                                colors.primary,
                              ],
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          start: constraints.maxWidth * position - _dotSize / 2,
                          child: Container(
                            width: _dotSize,
                            height: _dotSize,
                            decoration: BoxDecoration(
                              color: colors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.primary,
                                width: 4,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.nowPlayingEnergyCalm,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      l10n.nowPlayingEnergyEnergetic,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
