import '../../../data/backup/song_restore_result.dart';
import 'restore_actions.dart';

/// What the screens do with a file that was looked into for songs; null when it is read the usual way.
/// [madeAt] as its name says, else as the backup says.
RestoreOpening? openingWithSongs(
  PickedRestore picked,
  String fileName,
  DateTime? madeAt,
  Future<RestoreOpening?> Function() openAgain,
) => switch (picked) {
  PickedRestoreUsualWay() => null,
  PickedRestoreWithSongs(:final document) => RestoreWithSongs(
    fileName,
    picked,
    madeAt ?? document.createdAt,
  ),
  PickedRestoreNeedsMusicAccess() => RestoreNeedsMusicAccess(openAgain),
  PickedRestoreSaveToPhoneFirst() => const RestoreSaveToPhoneFirst(),
  PickedRestoreWrongFile(:final problem) => RestoreWrongFile(fileName, problem),
  PickedRestoreUnreadable(:final isPhoneFull) => RestoreUnreadable(
    fileName,
    isPhoneFull: isPhoneFull,
  ),
};
