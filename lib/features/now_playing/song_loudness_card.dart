import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../data/providers.dart';
import '../../platform/models.dart';
import 'now_playing_host.dart';
import 'song_info_parts.dart';
import 'song_loudness_scale.dart';
import 'song_loudness_wording.dart';

/// What the card's hidden text is laid out for until the player has answered, so that the card
/// opens at about the height it keeps. Only the answer knows of a ReplayGain tag: a song that has
/// one but was not measured makes the card grow.
const _likelyMeasured = LevelledSong(
  loudnessLufs: -22.5,
  origin: LoudnessOrigin.measured,
  isLevellingOn: true,
  targetLufs: -14,
  gainDb: 8.5,
  missingDb: 0,
  isFromNextStart: false,
  outputKind: SoundOutputKind.phoneSpeaker,
  outputName: '',
);
final _likelyUnmeasured = _likelyMeasured.copyWith(
  loudnessLufs: -14,
  origin: LoudnessOrigin.notMeasuredYet,
  gainDb: 0,
);

/// Song info's "Loudness" (design `song-info-loudness`): how loud the song is, what loudness
/// levelling does to it on the output in use, a scale, and the way to the levelling settings.
class SongLoudnessCard extends ConsumerWidget {
  const SongLoudnessCard({super.key, required this.song, required this.isMeasured});

  /// Null until the player has answered: then only the label and the link show.
  final LevelledSong? song;

  /// The database has a loudness for the song: how high the card opens.
  final bool isMeasured;

  static const double _linkHeight = 40;
  static const double _linkTopGap = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final known = song;
    final facts = _LoudnessFacts(
      song: known ?? (isMeasured ? _likelyMeasured : _likelyUnmeasured),
      targetsLufs: ref.watch(tuningProvider.select((t) => t.sound.loudnessTargetsLufs)),
    );
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.surface, borderRadius: AppRadii.cardRadius),
      child: MinTouchTargetArea(
        child: Padding(
          padding: songInfoRowPadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  AppIcons.volumeUp,
                  size: songInfoRowIconSize,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: songInfoRowIconGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.songInfoLoudnessLabel, style: songInfoLabelStyle(context)),
                          // Hidden from the eye and from screen readers, but it takes its room.
                          if (known == null)
                            Visibility(
                              visible: false,
                              maintainState: true,
                              maintainAnimation: true,
                              maintainSize: true,
                              child: facts,
                            )
                          else
                            facts,
                        ],
                      ),
                    ),
                    const SizedBox(height: _linkTopGap),
                    MinTouchTarget(
                      child: TextButton(
                        onPressed: () => ref.read(nowPlayingHostProvider).openLevelling(context),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, _linkHeight),
                          padding: EdgeInsets.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          alignment: AlignmentDirectional.centerStart,
                        ),
                        child: Text(l10n.songInfoLoudnessSettings),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The value, the sentence and the scale.
class _LoudnessFacts extends StatelessWidget {
  const _LoudnessFacts({required this.song, required this.targetsLufs});

  final LevelledSong song;
  final List<double> targetsLufs;

  static const double _sentenceTopGap = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final wording = SongLoudnessWording(l10n, song, targetsLufs: targetsLufs);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wording.value,
          style: songInfoValueStyle(context).copyWith(fontFeatures: AppFonts.tabularFigures),
        ),
        if (song.origin == LoudnessOrigin.tag)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: SongInfoHintBadge(text: l10n.songInfoLoudnessFromTag, isStrong: true),
          ),
        const SizedBox(height: _sentenceTopGap),
        Text.rich(
          TextSpan(children: _spans(wording.sentence)),
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: colors.onSurface),
        ),
        for (final note in [?wording.nextStartNote, ?wording.softeningNote])
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(note, style: context.appText.note.copyWith(color: colors.onSurfaceVariant)),
          ),
        if (song.isLoudnessKnown)
          SongLoudnessScale(song: song, afterLabel: l10n.songInfoLoudnessKeyAfter),
        if (wording.unitNote case final note?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(note, style: songInfoLabelStyle(context)),
          ),
      ],
    );
  }

  static List<TextSpan> _spans(LoudnessSentence sentence) {
    final spans = <TextSpan>[];
    var rest = sentence.text;
    for (final part in sentence.strongParts) {
      final start = rest.indexOf(part);
      if (start < 0) continue;
      spans
        ..add(TextSpan(text: rest.substring(0, start)))
        ..add(
          TextSpan(
            text: part,
            style: const TextStyle(fontWeight: AppFontWeights.semiBoldPlus),
          ),
        );
      rest = rest.substring(start + part.length);
    }
    return spans..add(TextSpan(text: rest));
  }
}
