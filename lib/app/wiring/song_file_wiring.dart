import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/song_file/song_file_seam.dart';
import '../../core/speed_pitch/speed_pitch_format.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/playback/speed_pitch_controller.dart';
import '../../data/providers.dart';
import '../../data/sound/effects_controller.dart';
import '../../features/library_scan/library_scan_view_model.dart';
import '../../features/library_scan/library_folder_check.dart';
import '../../features/now_playing/now_playing_view_model.dart' show nowPlayingPlayerStateProvider;
import '../../features/song_file/song_file_notifications.dart';
import '../../features/song_file/song_file_sheet.dart';
import '../../features/song_file/song_file_state.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import '../../shared/effects/effects_wording.dart';
import '../../platform/song_file_service.dart';
import 'song_file_job_wiring.dart';
import 'song_file_play.dart';

/// More effects than this read "4 effects".
const int _mostEffectNames = 3;

/// Reads where the library looks now, for the sheet and for the app's message.
final songFileFolderCheckProvider = Provider<Future<SongFileFolderCheck> Function()>(
  (ref) => () async {
    final isShown = await ref.read(libraryFolderCheckProvider).read();
    return (folder) => isShown(folder ?? _startFolder);
  },
);

const ExportFolder _startFolder = ExportFolder(
  treeUri: '',
  storageRoot: phoneStorageRoot,
  relativePath: songFileStartFolder,
  label: songFileStartFolder,
);

/// The ways in, shown only while the phone's side is there.
List<Override> songFileOverrides() => [
  openSongFileProvider.overrideWith(
    (ref) => ref.watch(isSongFileServiceReadyProvider)
        ? (context, songId) => unawaited(
            openSongFileSheet(
              context,
              songId,
              onPlay: (saved) => unawaited(ref.read(songFilePlayProvider).play(saved)),
            ),
          )
        : null,
  ),
  findSavedSongFileProvider.overrideWith(
    (ref) =>
        () => ref.read(libraryScanProvider.notifier).scanAfterChange(),
  ),
  songFileRowSongProvider.overrideWith((ref) {
    final songId = ref.watch(
      nowPlayingPlayerStateProvider.select((state) => state.value?.currentSongId),
    );
    return songId == null || isOpenedFile(songId) ? null : songId;
  }),
  ...songFileJobOverrides(),
];

/// Opens "Save as a song file" for a song of the library. Does nothing when the song is gone.
/// [onPlay] is Play after a save; the sheet is closed by then. [failedSave] is the one to try again.
Future<void> openSongFileSheet(
  BuildContext context,
  int songId, {
  required ValueChanged<SongFileSaved> onPlay,
  SongFileStatus? failedSave,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final songs = await container.read(libraryRepositoryProvider).presentSongsByIds([songId]);
  final isInLibrary = await container.read(songFileFolderCheckProvider)();
  final sound = await container.read(soundServiceProvider).read();
  final song = songs.firstOrNull;
  if (song == null || !context.mounted) return;
  final source = SongFileSource(
    mediaStoreId: song.mediaStoreId,
    songId: song.id,
    title: song.title,
    editedWord: l10n.songFileEditedWord,
    isEqualizerOn: doesEqualizerChange(sound.activeOutput?.sound),
    failedSave: failedSave,
    opening: Object(),
  );
  await showAppBottomSheet<void>(
    context: context,
    builder: (_) => Consumer(
      builder: (_, ref, _) {
        final effects = ref.watch(effectsSummaryProvider);
        return SongFileSheet(
          source: source,
          artist: shownArtist(song.artist, l10n.unknownArtist),
          heard: heardWords(l10n, effects, ref.watch(speedPitchProvider)),
          isInLibrary: isInLibrary,
          areEffectsOn: effects.isPlaying,
          onPlay: onPlay,
          onClosedWhileSaving: () {
            final hasNotifications = container.read(songFileNotificationsProvider);
            if (messenger.mounted) {
              showAppSnackBarOn(
                messenger,
                message: hasNotifications ? l10n.songFileGoesOn : l10n.songFileGoesOnQuiet,
              );
            }
          },
        );
      },
    ),
  );
}

/// Whether the equalizer of an output is on and does anything.
bool doesEqualizerChange(OutputSound? sound) =>
    sound != null &&
    sound.isEqOn &&
    (sound.hasAutoEq ||
        sound.bassDb != 0 ||
        sound.trebleDb != 0 ||
        sound.points.any((point) => point.gainDb != 0));

/// "Slowed + reverb · speed 0.85× · pitch −2.8 st": what is heard now. Empty when nothing is set.
String heardWords(AppLocalizations l10n, EffectsSummary effects, SpeedPitch speedPitch) {
  final wording = EffectsWording(l10n);
  final format = SpeedPitchFormat(l10n);
  final names = [for (final effect in effects.effects) wording.nameOf(effect)];
  final sound = switch (wording.sourceName(effects)) {
    _ when !effects.isPlaying => null,
    final name? when effects.pickedId != null => name,
    final name? => l10n.songFileInsideChanged(name),
    null when names.length > _mostEffectNames => l10n.songFileInsideEffects(names.length),
    null when names.isNotEmpty => names.join(', '),
    null => null,
  };
  return [
    ?sound,
    if (!speedPitch.isSpeedNormal) l10n.songFileInsideSpeed(format.speed(speedPitch.speed)),
    if (!speedPitch.isPitchNormal)
      l10n.songFileInsidePitch(
        // The number and its unit stay on one line.
        format.pitch(speedPitch.pitchHeard).replaceAll(' ', '\u00A0'),
      ),
  ].join(' · ');
}
