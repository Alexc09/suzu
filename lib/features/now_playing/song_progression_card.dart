import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import 'chords/chord_progression_content.dart';
import 'chords/chords_view_model.dart';
import 'now_playing_mode.dart';
import 'now_playing_view_model.dart';
import 'song_info_parts.dart';

/// Song info's "Chord progression" (design `song-info-progression`): what the sheet of the same name
/// shows, from the saved chords. It never starts an analysis.
class SongProgressionCard extends ConsumerStatefulWidget {
  const SongProgressionCard({super.key, required this.songId});

  final int songId;

  @override
  ConsumerState<SongProgressionCard> createState() => _SongProgressionCardState();
}

class _SongProgressionCardState extends ConsumerState<SongProgressionCard> {
  Animation<double>? _opening;

  /// The sheet has stopped moving. Working out the progression of a long song takes longer than a
  /// frame, so it waits for that.
  bool _isOpen = false;

  int get _songId => widget.songId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isOpen) return;
    _opening?.removeStatusListener(_onOpening);
    _opening = ModalRoute.of(context)?.animation;
    _isOpen = _opening?.isCompleted ?? true;
    if (!_isOpen) _opening!.addStatusListener(_onOpening);
  }

  @override
  void dispose() {
    _opening?.removeStatusListener(_onOpening);
    super.dispose();
  }

  void _onOpening(AnimationStatus status) {
    if (!status.isCompleted) return;
    _opening!.removeStatusListener(_onOpening);
    setState(() => _isOpen = true);
  }

  void _openChords() {
    Navigator.of(context).pop();
    ref.read(chordsAskedProvider.notifier).ask();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Null while the saved chords are being read.
    final hasChords = ref.watch(
      songChordChoiceProvider(
        _songId,
      ).select((choice) => choice == null ? null : choice.shown != null),
    );
    // The chords on Now playing are those of the song that plays.
    final isPlayingSong = ref.watch(nowPlayingSongIdProvider.select((id) => id == _songId));
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.surface, borderRadius: AppRadii.cardRadius),
      child: Padding(
        padding: songInfoRowPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                AppIcons.repeat,
                size: songInfoRowIconSize,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppLocalizations.of(context).chordProgression,
                    style: songInfoLabelStyle(context),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (hasChords == false || (hasChords == true && _isOpen))
                    ChordProgressionContent(
                      songId: _songId,
                      place: ProgressionPlace.songInfo,
                      onOpenChords: isPlayingSong ? _openChords : null,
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
