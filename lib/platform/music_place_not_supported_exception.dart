/// Thrown when the folder picked as a music place has no path on phone storage or an SD card
/// (for example a folder on a cloud drive, or a whole storage volume).
class MusicPlaceNotSupportedException implements Exception {
  const MusicPlaceNotSupportedException();

  /// The error code the Kotlin side sends (LibraryBridge.FOLDER_NOT_SUPPORTED_CODE).
  static const String platformCode = 'folder-not-supported';

  @override
  String toString() => 'MusicPlaceNotSupportedException: the folder has no path on this phone';
}
