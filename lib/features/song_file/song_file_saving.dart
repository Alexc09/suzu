import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';
import '../../platform/song_file_service.dart';
import 'song_file_note.dart';
import 'song_file_state.dart';
import 'song_file_words.dart';

/// How far the save is. Close leaves it running.
class SongFileSavingView extends StatelessWidget {
  const SongFileSavingView({
    super.key,
    required this.saving,
    required this.hasNotifications,
    required this.onCancel,
    required this.onClose,
  });

  final SongFileSaving saving;

  /// The phone's notifications show how far it is.
  final bool hasNotifications;
  final VoidCallback onCancel;
  final VoidCallback onClose;

  static const int _wholePercent = 100;

  /// The screen reader says the percent by itself only this often.
  static const int _spokenStep = 25;
  static const double _barHeight = 6;

  /// A line of 40 for the 32 high number.
  static const double _numberHeight = 40 / 32;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final percent = saving.percent?.clamp(0, _wholePercent);
    return BottomSheetFrame(
      title: l10n.songFileSavingTitle,
      subtitle: l10n.songFileSavingName(saving.fileName),
      footer: SheetActions(
        children: [
          PillButton(label: l10n.songFileCancel, style: PillButtonStyle.tonal, onPressed: onCancel),
          PillButton(label: l10n.close, onPressed: onClose),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                if (percent != null)
                  Text(
                    l10n.songFilePercent(percent),
                    style: context.appText.tempoNumber.copyWith(
                      height: _numberHeight,
                      fontFeatures: AppFonts.tabularFigures,
                      color: context.colors.onSurface,
                    ),
                  ),
                Semantics(
                  container: true,
                  liveRegion: true,
                  label: l10n.songFileSavingTitle,
                  value: percent == null
                      ? null
                      : l10n.songFilePercent(percent - percent % _spokenStep),
                  child: ExcludeSemantics(
                    child: LinearProgressIndicator(
                      value: percent == null ? null : percent / _wholePercent,
                      minHeight: _barHeight,
                      borderRadius: BorderRadius.circular(_barHeight / 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SongFileNote(hasNotifications ? l10n.songFileSavingNote : l10n.songFileSavingNoteQuiet),
        ],
      ),
    );
  }
}

/// The new file is there. Play only for one that Suzu finds in its library.
class SongFileSavedView extends StatelessWidget {
  const SongFileSavedView({
    super.key,
    required this.saved,
    required this.folder,
    required this.isInLibrary,
    required this.areEffectsOn,
    required this.onDone,
    required this.onPlay,
  });

  final SongFileSaved saved;
  final String folder;

  /// Whether Suzu looks for songs in [folder].
  final bool isInLibrary;
  final bool areEffectsOn;
  final VoidCallback onDone;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final size = SongFileWords(l10n).size(saved.bytes);
    final canPlay = saved.isFolderKnown && isInLibrary && saved.mediaStoreId != null;
    return BottomSheetFrame(
      title: l10n.songFileSavedTitle,
      footer: SheetActions(
        children: [
          PillButton(
            label: l10n.songFileDone,
            style: canPlay ? PillButtonStyle.tonal : PillButtonStyle.filled,
            onPressed: onDone,
          ),
          if (canPlay)
            PillButton(
              label: l10n.play,
              icon: AppIcons.playArrow,
              isIconFilled: true,
              onPressed: onPlay,
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Outcome(
            icon: AppIcons.checkCircle,
            title: l10n.songFileSavedName(saved.fileName),
            message: !saved.isFolderKnown
                ? l10n.songFileSavedFolderUnknown(size)
                : isInLibrary
                ? l10n.songFileSavedInLibrary(folder, size)
                : l10n.songFileSavedOutside(folder, size),
          ),
          if (canPlay) ?_note(l10n),
        ],
      ),
    );
  }

  /// What Play switches off.
  Widget? _note(AppLocalizations l10n) => switch ((areEffectsOn, saved.hasEqualizer)) {
    (true, true) => SongFileNote(l10n.songFileSavedEffectsEqualizerNote),
    (true, false) => SongFileNote(l10n.songFileSavedEffectsNote),
    (false, true) => SongFileNote(l10n.songFileSavedEqualizerNote),
    (false, false) => null,
  };
}

/// Nothing was saved, and why.
class SongFileFailedView extends StatelessWidget {
  const SongFileFailedView({
    super.key,
    required this.problem,
    required this.message,
    required this.onCancel,
    required this.onTryAgain,
  });

  final SongFileProblem problem;
  final String message;
  final VoidCallback onCancel;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isRoom = problem == SongFileProblem.noSpace;
    return BottomSheetFrame(
      title: isRoom ? l10n.songFileNoRoomTitle : l10n.songFileFailedTitle,
      footer: SheetActions(
        children: [
          PillButton(label: l10n.songFileCancel, style: PillButtonStyle.tonal, onPressed: onCancel),
          PillButton(label: l10n.songFileTryAgain, onPressed: onTryAgain),
        ],
      ),
      child: _Outcome(icon: isRoom ? AppIcons.sdCardAlert : AppIcons.errorIcon, message: message),
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome({required this.icon, required this.message, this.title});

  final IconData icon;
  final String? title;
  final String message;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(32, 24, 32, 8);

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: EmptyState(icon: icon, title: title, message: message, padding: _padding),
  );
}
