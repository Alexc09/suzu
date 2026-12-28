import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/backup/backup_providers.dart';
import '../../../data/backup/restore_library.dart';
import '../../../data/backup/song_restores.dart';
import '../../../data/providers.dart';
import '../../../platform/providers.dart';
import 'backup_wiring.dart';
import 'restore_actions.dart';

/// The library that a restore with songs fills. lib/app fills it in; without it no restore finishes.
final restoreLibraryProvider = Provider<RestoreLibrary>((ref) => const NoRestoreLibrary());

/// Restores backups with songs in them. One for the whole run of the app, so it doesn't watch what a
/// restore of the settings replaces, but reads it each time.
final songRestoresProvider = Provider<SongRestores>(
  (ref) => SongRestores(
    service: ref.watch(songRestoreServiceProvider),
    db: ref.watch(databaseProvider),
    library: ref.watch(restoreLibraryProvider),
    tuning: ref.watch(tuningProvider).backup,
    folder: () => ref.read(backupFolderProvider),
    readFile: (path) => ref.read(backupServiceProvider).readFile(path),
    restoreUserData: (document) => ref.read(restoreActionsProvider).restore(document),
    undoUserData: (outcome) => ref.read(restoreActionsProvider).undo(outcome),
    hasMusicAccess: () => ref.read(libraryServiceProvider).hasAudioPermission(),
  ),
);
