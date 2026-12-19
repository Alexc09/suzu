import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// "Turn it back on": asks Android for music access. Where Android shows no dialog any more, a
/// request would do nothing, so this opens the app's page in Android's settings instead. Returns
/// whether access is on now.
Future<bool> turnOnMusicAccess(Ref ref) async {
  final library = ref.read(libraryServiceProvider);
  final system = ref.read(systemServiceProvider);
  if (await library.isAudioPermissionBlocked()) {
    await system.openAppSettings();
    return false;
  }
  return library.requestAudioPermission();
}
