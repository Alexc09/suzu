import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../../core/l10n/app_localizations.dart';
import '../../platform/song_file_service.dart';
import 'song_file_name.dart';
import 'song_file_state.dart';

/// The sentences of the sheet "Save as a song file" that depend on its state.
class SongFileWords {
  const SongFileWords(this._l10n);

  final AppLocalizations _l10n;

  static const double _megabyte = 1e6;
  static const double _gigabyte = 1e9;

  /// From here a size has no decimal.
  static const double _wholeMegabytesFrom = 10;
  static const double _smallestMegabytes = 0.1;

  /// The types of songs that can be saved, as far as the phone can. An Ogg song is saved as Opus.
  static const Set<String> _types = {'mp3', 'flac', 'wav', songFileM4a, 'ogg', 'opus'};

  /// "3.1 MB", "14 MB", "21.4 GB".
  String size(int bytes) {
    final megabytes = bytes / _megabyte;
    if (megabytes.round() >= _gigabyte / _megabyte) {
      return _l10n.exportGigabytes(_oneDecimal(bytes / _gigabyte));
    }
    return megabytes >= _wholeMegabytesFrom
        ? _l10n.exportMegabytes(megabytes.round())
        : _l10n.songFileMegabytes(_oneDecimal(math.max(_smallestMegabytes, megabytes)));
  }

  String _oneDecimal(double value) => NumberFormat('0.0', _l10n.localeName).format(value);

  /// "MP3, 320 kbps · 21.4 GB free", without the room when the storage does not say it.
  String sizeNote(SongFilePlan plan) {
    final type = plan.extension.toUpperCase();
    final kbps = plan.kbps;
    final kind = kbps == null ? _l10n.songFileKindLossless(type) : _l10n.songFileKind(type, kbps);
    final free = plan.freeBytes;
    return free == null ? kind : _l10n.songFileSizeNote(kind, size(free));
  }

  String nameProblem(SongFileNameProblem problem, {required String folder}) => switch (problem) {
    EmptySongFileName() => _l10n.songFileNameEmpty,
    ForbiddenSignsInSongFileName(:final signs) => _l10n.songFileNameSigns(
      signs.map(_l10n.songFileNameSign).reduce(_l10n.songFileNameSignAnd),
    ),
    HiddenSongFileName() => _l10n.songFileNameHidden,
    SongFileNameTooLong() => _l10n.songFileNameTooLong(songFileNameMaxCharacters),
    SongFileNameTooManyBytes() => _l10n.songFileNameTooManyBytes,
    SongFileNameTaken(:final fileName) => _l10n.songFileNameTaken(fileName, folder),
  };

  /// Why Save can't be tapped, or null when it can.
  String? blocked(SongFileState state) {
    if (state.otherSave != null) return _l10n.songFileOtherSave;
    if (!state.isRefused) return null;
    return state.isTooLongForM4a
        ? _l10n.songFileTooLongForM4a
        : _notSupported(state.plan?.extension);
  }

  String _notSupported(String? extension) =>
      extension == null || extension.isEmpty || _types.contains(extension.toLowerCase())
      ? _l10n.songFileSongNotSupported
      : _l10n.songFileKindNotSupported(extension.toUpperCase());

  String failure(SongFileFailed failed, SongFileState state) => switch (failed.problem) {
    SongFileProblem.noSpace => _noRoom(state.plan),
    SongFileProblem.folderUnavailable => _l10n.songFileFolderGone(state.folderLabel),
    SongFileProblem.songUnreadable => _l10n.songFileSongUnreadable(state.source.title),
    SongFileProblem.notSupported => _notSupported(state.extension),
    SongFileProblem.tooLarge =>
      failed.fileName.endsWith('.$songFileM4a')
          ? _l10n.songFileTooLongForM4a
          : _l10n.songFileTooLarge,
    SongFileProblem.nameTaken ||
    SongFileProblem.writeFailed => _l10n.songFileFailed(failed.fileName, state.source.title),
  };

  /// With the numbers only when they explain it: the room can also run out while saving.
  String _noRoom(SongFilePlan? plan) {
    final free = plan?.freeBytes;
    return plan == null || free == null || plan.hasRoom
        ? _l10n.songFileNoRoomLeft
        : _l10n.songFileNoRoom(size(plan.neededBytes), size(free));
  }
}
