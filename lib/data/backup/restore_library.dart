/// What `switchOn` did. Folder paths as Android has them, `/storage/emulated/0/Music/Pop`.
typedef RestoredFolders = ({
  /// The library looks in them since now. True: the user had switched the folder off.
  Map<String, bool> switchedOn,

  /// The user switched them off, and they stay off.
  Set<String> keptOff,
});

/// How a scan of the library ended.
enum RestoreScan { done, noMusicAccess, failed }

/// The library, for a restore that brought songs back: it must know them before the playlists come.
abstract interface class RestoreLibrary {
  /// Makes the library look in the folders of the restored songs, and in no other folder. [ofNewSongs]
  /// got a song from this restore, so they are switched on whatever the user had chosen: the user asked
  /// for these songs. [ofSongsHere] stay off when the user switched them off (unticked them, or removed
  /// Music or Download from the places). A folder that Android doesn't list yet is done by a later call.
  Future<RestoredFolders> switchOn({
    required Set<String> ofNewSongs,
    required Set<String> ofSongsHere,
  });

  /// Reads the songs of all folders that are on. Never throws.
  Future<RestoreScan> scan();
}

/// Finds no songs, so that nothing is ever restored: for a test or an engine without the library.
class NoRestoreLibrary implements RestoreLibrary {
  const NoRestoreLibrary();

  @override
  Future<RestoredFolders> switchOn({
    required Set<String> ofNewSongs,
    required Set<String> ofSongsHere,
  }) async => (switchedOn: const <String, bool>{}, keptOff: const <String>{});

  @override
  Future<RestoreScan> scan() async => RestoreScan.failed;
}
