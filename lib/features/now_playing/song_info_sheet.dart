import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/format/artist_name.dart';
import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/database/enums.dart';
import '../../data/repositories/favourites_repository.dart' show maxStars, minStars;
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';
import 'song_family_rows.dart';
import 'song_info_parts.dart';
import 'song_info_seams.dart';
import 'song_tags.dart';
import 'song_tags_wording.dart';

/// Opens Song info for [songId] (spec §4.11).
Future<void> showSongInfoSheet(BuildContext context, int songId) => showAppBottomSheet<void>(
  context: context,
  builder: (_) => SongInfoSheet(songId: songId, openerContext: context),
);

/// Song info (spec §4.11): rating, the AI tags read-only with the honesty rules, and the file.
/// Each tag row's "Wrong?" (or "Change" once fixed) opens the tag-fix sheet through the host.
///
/// Ends with "Delete from phone" (Now playing has no song ⋮ in the design, so it lives here).
class SongInfoSheet extends ConsumerWidget {
  const SongInfoSheet({super.key, required this.songId, required this.openerContext});

  final int songId;

  /// The context that opened the sheet. It outlives the sheet, so Delete from phone runs there
  /// after the sheet closes.
  final BuildContext openerContext;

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
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    final tags = details.tags;
    final isAiOn = ref.watch(aiEnabledProvider);
    final seams = ref.watch(songInfoSeamsProvider);
    final editTags = seams.editTags;
    final undoTagFix = seams.undoTagFix;
    return BottomSheetFrame(
      title: l10n.nowPlayingSongInfo,
      subtitle: l10n.nowPlayingSongInfoSubtitle(song.title, artist),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Design `.info`: 4 above each card, after the head's 12.
            const SizedBox(height: AppSpacing.xs),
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
              else
                _InfoBlock(
                  rows: [
                    ..._tagRows(
                      l10n,
                      tags,
                      onWrong: (field) =>
                          ref.read(nowPlayingHostProvider).openWrongTag(context, songId, field),
                      onUndo: undoTagFix == null
                          ? null
                          : (field) => undoTagFix(context, songId, field),
                    ),
                    ..._familyRows(context, ref, tags),
                  ],
                  footer: _addLinks(context, ref, tags),
                ),
              // Design `.sty-edit`: under the AI card, at the end, 4 below.
              if (editTags != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: PillButton(
                      label: l10n.songInfoEditTags,
                      icon: AppIcons.editNote,
                      style: PillButtonStyle.tonal,
                      isSmall: true,
                      onPressed: () => editTags(context, songId),
                    ),
                  ),
                ),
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
                  value: formatSongDuration(Duration(milliseconds: song.durationMs)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () {
                  final deleteSongs = ref.read(deleteSongsProvider);
                  Navigator.of(context).pop();
                  deleteSongs(openerContext, [songId]);
                },
                style: TextButton.styleFrom(
                  foregroundColor: colors.error,
                  minimumSize: const Size(0, AppSizes.minTouchTarget),
                ),
                icon: const Icon(AppIcons.delete),
                label: Text(l10n.deleteFromPhone),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _tagRows(
    AppLocalizations l10n,
    SongTags tags, {
    required void Function(LabelField field) onWrong,
    required void Function(LabelField field)? onUndo,
  }) {
    _InfoRow row(
      LabelField field,
      IconData icon,
      String label,
      String value, {
      String? hint,
      bool isHintStrong = false,
    }) {
      final isFixed = tags.isFixed(field);
      return _InfoRow(
        icon: icon,
        label: label,
        value: value,
        hint: hint,
        isHintStrong: isHintStrong,
        isFixed: isFixed,
        aiSaid: isFixed ? tags.aiSaid(l10n, field) : null,
        onUndo: onUndo == null ? null : () => onUndo(field),
        onWrong: () => onWrong(field),
      );
    }

    final tempo = tags.tempoValue(l10n);
    final key = tags.keyValue(l10n);
    return [
      row(
        LabelField.style,
        AppIcons.graphicEq,
        l10n.nowPlayingStyleLabel,
        tags.styleValue(l10n),
        hint: tags.styleHint(l10n),
        isHintStrong: tags.styleConfidence == StyleConfidence.sure,
      ),
      row(LabelField.vocals, AppIcons.mic, l10n.nowPlayingVoiceLabel, tags.voiceValue(l10n)),
      row(
        LabelField.language,
        AppIcons.translate,
        l10n.nowPlayingLanguageLabel,
        tags.languageValue(l10n),
        hint: tags.languageHint(l10n),
      ),
      if (tempo != null) row(LabelField.bpm, AppIcons.speed, l10n.nowPlayingTempoLabel, tempo),
      if (key != null) row(LabelField.key, AppIcons.musicNote, l10n.nowPlayingKeyLabel, key),
      row(LabelField.mood, AppIcons.mood, l10n.nowPlayingMoodLabel, tags.moodValue(l10n)),
    ];
  }

  /// "Sound" and "Instruments" after Mood, then Energy (design 2026-12-04).
  List<Widget> _familyRows(BuildContext context, WidgetRef ref, SongTags tags) {
    final host = ref.read(nowPlayingHostProvider);
    final views = [?tags.sounds, ?tags.instruments];
    return [
      for (final view in views)
        ?songFamilyRow(
          family: view.family,
          view: view,
          onWrong: (tappedTag) =>
              host.openWrongFamilyTag(context, songId, view.family, tappedTag: tappedTag),
          onUndo: () => host.undoFamilyFix(context, songId, view.family),
        ),
      _EnergyRow(tags: tags),
    ];
  }

  /// "Add a sound tag" / "Add an instrument" at the end of the card, with no
  /// line above (design `.sty-addtags`).
  Widget? _addLinks(BuildContext context, WidgetRef ref, SongTags tags) {
    final host = ref.read(nowPlayingHostProvider);
    return addFamilyTagLinks(
      views: [?tags.sounds, ?tags.instruments],
      onAdd: (family) => host.openWrongFamilyTag(context, songId, family),
    );
  }
}

/// Stars are 30 (spec §2 "Star rating").
const double _starIconSize = 30;

class _RatingBlock extends ConsumerWidget {
  const _RatingBlock({required this.songId});

  final int songId;

  /// The stars are pulled 12 towards the start, so the first star's glyph
  /// lines up with the label (design `.stars` margin 2 0 0 −12).
  static const double _starsPull = 12;
  static const double _starsTopGap = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final rating = ref.watch(songRatingProvider(songId)).value;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return _Block(
      child: Padding(
        padding: songInfoRowPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.starRate, size: songInfoRowIconSize, color: colors.onSurfaceVariant),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.nowPlayingRatingLabel, style: songInfoLabelStyle(context)),
                  const SizedBox(height: _starsTopGap),
                  Transform.translate(
                    offset: Offset(isRtl ? _starsPull : -_starsPull, 0),
                    child: Wrap(
                      children: [
                        for (var stars = minStars; stars <= maxStars; stars++)
                          IconButton(
                            onPressed: () =>
                                ref.read(songRatingProvider(songId).notifier).tapStar(stars),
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
                  ),
                  Text(
                    rating == null ? l10n.nowPlayingRatingNote : l10n.nowPlayingRatingNoteRated,
                    style: songInfoLabelStyle(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rows inside a `surface` card, with a full-width line between rows
/// (spec §2 "Info block", design `.info` / `.irow + .irow`). [footer] ends
/// the card with no line above it.
class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.rows, this.footer});

  final List<Widget> rows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => _Block(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) Divider(height: 1, thickness: 1, color: context.colors.outlineVariant),
          rows[i],
        ],
        ?footer,
      ],
    ),
  );
}

class _Block extends StatelessWidget {
  const _Block({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: context.colors.surface, borderRadius: AppRadii.cardRadius),
    child: child,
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
    this.aiSaid,
    this.onUndo,
    this.onWrong,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? hint;
  final bool isHintStrong;
  final bool isFixed;

  /// "AI said: …" on a fixed row.
  final String? aiSaid;

  /// "Undo" on a fixed row; null hides it.
  final VoidCallback? onUndo;

  /// "Wrong?" (or "Change" on a fixed row); null hides the button.
  final VoidCallback? onWrong;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final wrong = onWrong;
    // The row's padding gives "Wrong?" and Undo room for 48 dp touch areas.
    return MinTouchTargetArea(
      child: Padding(
        padding: wrong == null ? songInfoRowPadding : songInfoTagRowPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon, size: songInfoRowIconSize, color: colors.onSurfaceVariant),
            ),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: songInfoLabelStyle(context)),
                    Text(value, style: songInfoValueStyle(context, isFixed: isFixed)),
                    if (hint != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: _HintBadge(text: hint!, isStrong: isHintStrong),
                      ),
                    if (isFixed) SongInfoFixLine(aiSaid: aiSaid ?? '', onUndo: onUndo),
                  ],
                ),
              ),
            ),
            if (wrong != null)
              SongInfoWrongButton(
                isFixed: isFixed,
                semanticLabel: l10n.songInfoRowWrongLabel(label),
                onPressed: wrong,
              ),
          ],
        ),
      ),
    );
  }
}

/// Spec §2 "Hint badge": strong is filled, weak has a dashed border and muted text.
class _HintBadge extends StatelessWidget {
  const _HintBadge({required this.text, required this.isStrong});

  final String text;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: isStrong ? colors.onSecondaryContainer : colors.onSurfaceVariant,
        ),
      ),
    );
    if (!isStrong) {
      return CustomPaint(
        painter: DashedBorderPainter(color: colors.outlineVariant, radius: songInfoBadgeCorner),
        child: label,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: songInfoBadgeRadius,
      ),
      child: label,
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

  /// Track → "Calm / Energetic" (design `.energy-ends` margin-top 6).
  static const double _endsGap = 6;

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
      child: Padding(
        padding: songInfoRowPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.bolt, size: songInfoRowIconSize, color: colors.onSurfaceVariant),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.nowPlayingEnergyLabel, style: songInfoLabelStyle(context)),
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
                                colors: [colors.secondaryContainer, colors.primary],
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
                                border: Border.all(color: colors.primary, width: 4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: _endsGap),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.nowPlayingEnergyCalm,
                        style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      Text(
                        l10n.nowPlayingEnergyEnergetic,
                        style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
