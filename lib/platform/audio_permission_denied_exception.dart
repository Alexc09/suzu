/// Thrown when a library call needs the audio permission and it is not granted.
class AudioPermissionDeniedException implements Exception {
  const AudioPermissionDeniedException();

  /// The error code the Kotlin side sends (LibraryBridge.PERMISSION_DENIED_CODE).
  static const String platformCode = 'permission-denied';

  @override
  String toString() =>
      'AudioPermissionDeniedException: the audio permission is not granted';
}
