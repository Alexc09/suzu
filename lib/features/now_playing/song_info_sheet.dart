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
import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/sheet_message.dart';
import '../../data/analysis/analysis_running.dart' show failedAnalysisProvider;
import '../../data/database/enums.dart';
import '../../data/logic/long_mix.dart' show LongFileState;
import '../../data/repositories/favourites_repository.dart' show maxStars, minStars;
import '../../platform/models.dart' show LevelledSong, LoudnessOrigin;
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';
import 'song_info_parts.dart';
import 'song_info_seams.dart';
import 'song_instrument_rows.dart';
import 'song_loudness.dart';
import 'song_loudness_card.dart';
import 'song_progression_card.dart';
import 'song_tags.dart';
import 'song_tags_wording.dart';

/// Opens Song info for [songId] (spec §4.11). Its messages ("Marked as one piece" with Undo) show
/// over the sheet, and move to the page when it closes.
Future<void> showSongInfoSheet(BuildContext context, int songId) async {
  final page = ScaffoldMessenger.of(context);
  final message = SheetMessage();
  await showAppBottomSheet<void>(
    context: context,
    builder: (_) => SheetMessageScope(
      message: message,
      child: SongInfoSheet(songId: songId, openerContext: context),
    ),
  );
  message.moveToPage(page);
}

/// Song info (spec §4.11): rating, the AI tags read-only with the honesty rules, and the file.
/// Each tag row's "Wrong?" (or "Change" once fixed) swaps the sheet's content for the host's fix
/// view; its back arrow and the phone's Back return to Song info, where it was scrolled to.
///
/// Ends with "Delete from phone" (Now playing has no song ⋮ in the design, so it lives here).
class SongInfoSheet extends ConsumerStatefulWidget {
  const SongInfoSheet({super.key, required this.songId, required this.openerContext});

  final int songId;

  /// The context that opened the sheet. It outlives the sheet, so Delete from phone runs there
  /// after the sheet closes.
  final BuildContext openerContext;

  @override
  ConsumerState<SongInfoSheet> createState() => _SongInfoSheetState();
}

class _SongInfoSheetState extends ConsumerState<SongInfoSheet> {
  /// The "Wrong tag?" view that shows instead of Song info; null shows Song info.
  Widget? _fixView;

  int get songId => widget.songId;

  void _showFixView(Widget? view) {
    // Song info and a "Wrong tag?" view take each other's place.
    DoubleTapGuard.ignoreSecondTap(context);
    setState(() => _fixView = view);
  }

  void _closeFixView() => _showFixView(null);

  void _fixTag(LabelField field) => _showFixView(
    ref.read(nowPlayingHostProvider).wrongTagView(context, songId, field, onClose: _closeFixView),
  );

  void _fixFamily(TagFamily family, {String? tappedTag}) => _showFixView(
    ref
        .read(nowPlayingHostProvider)
        .wrongFamilyTagView(context, songId, family, tappedTag: tappedTag, onClose: _closeFixView),
  );

  void _undoFamilyFix(TagFamily family) =>
      ref.read(nowPlayingHostProvider).undoFamilyFix(context, songId, family);

  @override
  Widget build(BuildContext context) {
    final fixView = _fixView;
    return PopScope(
      canPop: fixView == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeFixView();
      },
      child: Stack(
        children: [
          // Kept while hidden, so it comes back scrolled to the same row.
          Visibility(
            visible: fixView == null,
            maintainState: true,
            child: ExcludeFocus(excluding: fixView != null, child: _songInfo(context)),
          ),
          ?fixView,
        ],
      ),
    );
  }

  /// The analysis job measures the loudness along with the tags, so a song without tags whose
  /// loudness it could not measure is one it could not analyse, unless it waits to be tried again.
  /// A loudness from the file's own tag, or none because the file can't be read, says nothing about
  /// that: then the job's list of failed songs does. Empty until that is known, so that the words
  /// don't change while they are read.
  String _noTagsText(AppLocalizations l10n, AsyncValue<LevelledSong?> loudness, int mediaStoreId) {
    final failed = ref.watch(failedAnalysisProvider);
    bool isUnknown(AsyncValue<Object?> answer) => answer.isLoading && !answer.hasValue;
    if (isUnknown(loudness) || isUnknown(failed)) return '';
    final hasFailed = switch (loudness.value?.origin) {
      LoudnessOrigin.cantBeMeasured => true,
      LoudnessOrigin.notMeasuredYet => false,
      LoudnessOrigin.tag ||
      LoudnessOrigin.measured ||
      null => failed.value?.contains(mediaStoreId) ?? false,
    };
    return hasFailed ? l10n.nowPlayingCantAnalyse : l10n.nowPlayingNotAnalysed;
  }

  Widget _songInfo(BuildContext context) {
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
    final loudness = ref.watch(songLoudnessProvider(songId));
    final isAiOn = ref.watch(aiEnabledProvider);
    final undoTagFix = ref.watch(songInfoSeamsProvider).undoTagFix;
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
                    // The mix rule needs no analysis, so a long file can be answered for now.
                    ?_longFileRow(
                      l10n,
                      details.longFile,
                      onWrong: _fixTag,
                      onUndo: undoTagFix == null
                          ? null
                          : (field) => undoTagFix(context, songId, field),
                    ),
                    SongInfoRow(
                      icon: AppIcons.autoAwesome,
                      label: l10n.nowPlayingTagsLabel,
                      value: _noTagsText(l10n, loudness, song.mediaStoreId),
                    ),
                  ],
                )
              else
                _InfoBlock(
                  rows: [
                    ..._tagRows(
                      l10n,
                      tags,
                      onWrong: _fixTag,
                      onUndo: undoTagFix == null
                          ? null
                          : (field) => undoTagFix(context, songId, field),
                    ),
                    _moodRow(l10n, tags),
                    ?_instrumentsRow(tags),
                    _EnergyRow(tags: tags),
                  ],
                  footer: _addInstrument(tags),
                ),
            ],
            const SizedBox(height: AppSpacing.md),
            SongProgressionCard(songId: songId),
            // Shown before the answer too, so that it doesn't push the rest down later. It goes only
            // when the phone can't read the file.
            if (loudness.value != null || (loudness.isLoading && !loudness.hasValue)) ...[
              const SizedBox(height: AppSpacing.md),
              SongLoudnessCard(song: loudness.value, isMeasured: details.isLoudnessMeasured),
            ],
            const SizedBox(height: AppSpacing.md),
            _InfoBlock(
              rows: [
                SongInfoRow(
                  icon: AppIcons.description,
                  label: l10n.nowPlayingFile,
                  value: '${song.relativePath}${song.fileName}',
                ),
                SongInfoRow(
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
                  deleteSongs(widget.openerContext, [songId]);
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

  /// The "Long file" row (design §1k); null when the file is not long and the user never
  /// answered.
  SongInfoRow? _longFileRow(
    AppLocalizations l10n,
    LongFileState longFile, {
    required void Function(LabelField field) onWrong,
    required void Function(LabelField field)? onUndo,
  }) {
    const field = LabelField.longFile;
    final value = longFile.rowValue(l10n);
    if (value == null) return null;
    return SongInfoRow(
      icon: longFile.isMix ? AppIcons.queueMusic : AppIcons.audioFile,
      label: l10n.songInfoLongFileLabel,
      value: value.value,
      hint: value.hint,
      isFixed: longFile.isFixed,
      aiSaid: longFile.isFixed ? longFile.appSaid(l10n) : null,
      isAppGuess: true,
      onUndo: onUndo == null ? null : () => onUndo(field),
      onWrong: () => onWrong(field),
    );
  }

  List<Widget> _tagRows(
    AppLocalizations l10n,
    SongTags tags, {
    required void Function(LabelField field) onWrong,
    required void Function(LabelField field)? onUndo,
  }) {
    SongInfoRow row(
      LabelField field,
      IconData icon,
      String label,
      String value, {
      String? hint,
      bool isHintStrong = false,
    }) {
      final isFixed = tags.isFixed(field);
      return SongInfoRow(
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
    final mixStyleHint = tags.mixStyleHint(l10n);
    // A mix's language comes from one part of it (design §1k).
    final mixLanguageHint = tags.isMix && tags.language is LanguageShown && !tags.isLanguageFixed
        ? l10n.songInfoMixLanguage
        : null;
    return [
      ?_longFileRow(l10n, tags.longFile, onWrong: onWrong, onUndo: onUndo),
      row(
        LabelField.style,
        AppIcons.graphicEq,
        l10n.nowPlayingStyleLabel,
        tags.styleValue(l10n),
        hint: mixStyleHint ?? tags.styleHint(l10n),
        isHintStrong: mixStyleHint == null && tags.styleConfidence == StyleConfidence.sure,
      ),
      row(LabelField.vocals, AppIcons.mic, l10n.nowPlayingVoiceLabel, tags.voiceValue(l10n)),
      row(
        LabelField.language,
        AppIcons.translate,
        l10n.nowPlayingLanguageLabel,
        tags.languageValue(l10n),
        hint: mixLanguageHint ?? tags.languageHint(l10n),
      ),
      if (tempo != null)
        row(
          LabelField.bpm,
          AppIcons.speed,
          l10n.nowPlayingTempoLabel,
          tempo,
          hint: tags.mixChangesHint(l10n, LabelField.bpm),
        ),
      if (key != null)
        row(
          LabelField.key,
          AppIcons.musicNote,
          l10n.nowPlayingKeyLabel,
          key,
          hint: tags.mixChangesHint(l10n, LabelField.key),
        ),
    ];
  }

  Widget _moodRow(AppLocalizations l10n, SongTags tags) {
    final isFixed = tags.moods.isFixed;
    return SongInfoRow(
      icon: AppIcons.mood,
      label: l10n.nowPlayingMoodLabel,
      value: tags.moodValue(l10n),
      hint: tags.mixMoodHint(l10n),
      keepsWordsWhole: true,
      isFixed: isFixed,
      aiSaid: isFixed ? tags.aiSaidMoods(l10n) : null,
      onUndo: () => _undoFamilyFix(TagFamily.mood),
      onWrong: () => _fixFamily(TagFamily.mood),
    );
  }

  Widget? _instrumentsRow(SongTags tags) => switch (tags.instruments) {
    final view? => songInstrumentsRow(
      view: view,
      onWrong: (tappedTag) => _fixFamily(TagFamily.instrument, tappedTag: tappedTag),
      onUndo: () => _undoFamilyFix(TagFamily.instrument),
    ),
    null => null,
  };

  Widget? _addInstrument(SongTags tags) => switch (tags.instruments) {
    final view? => addInstrumentLink(view: view, onAdd: () => _fixFamily(TagFamily.instrument)),
    null => null,
  };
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
                            onPressed: () {
                              // It would clear the stars that the first tap set.
                              DoubleTapGuard.ignoreSecondTap(context);
                              ref.read(songRatingProvider(songId).notifier).tapStar(stars);
                            },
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
