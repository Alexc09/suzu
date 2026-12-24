import 'dart:typed_data';

import 'models.dart';

/// The phone's music library: permission, folders, songs and covers.
///
/// Calls other than the permission ones throw [AudioPermissionDeniedException]
/// when the audio permission is not granted.
abstract interface class LibraryService {
  Future<bool> hasAudioPermission();

  /// Shows the system dialog when needed. Returns whether the audio permission
  /// is granted. Asks only for music, as onboarding's page says.
  Future<bool> requestAudioPermission();

  /// Android refused music access for good: [requestAudioPermission] shows no dialog any more, and
  /// only the app's page in Android's settings can turn it on.
  Future<bool> isAudioPermissionBlocked();

  /// Android 13+'s "send you notifications" dialog, asked when long work
  /// starts whose progress shows as a notification: song analysis, chords, saving a song as a file. True below 13.
  Future<bool> requestNotificationPermission();

  /// Every folder that directly holds audio, sorted by path.
  Future<List<MusicFolder>> listMusicFolders();

  /// Songs in the picked folders and their subfolders. [folderPaths] are
  /// [MusicFolder.path] values; an empty list finds nothing.
  Future<List<SongRecord>> scanSongs(List<String> folderPaths);

  /// Shows Android's folder picker and returns the picked folder as a music place: its path from
  /// the storage root with a trailing slash (`Podcasts/`), or null when the user cancels. Throws
  /// [MusicPlaceNotSupportedException] for a folder with no path (a cloud drive, a whole
  /// storage volume).
  Future<String?> pickMusicPlace();

  /// The cover as JPEG bytes, longer side at most [sizePx]; null when the song
  /// has no cover.
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx);

  /// Tells the notification, the widgets and the car that these songs may show another cover now
  /// (the app's own screens: `forgetCachedCovers`). They load only these again; the music plays on.
  Future<void> coversChanged(List<int> mediaStoreIds);
}
