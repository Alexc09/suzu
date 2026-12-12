import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Reads the installed app's version once at start, such as "1.1.0": pubspec's `version`, which
/// the Android build stamps into the app as its version name. About shows it under the wordmark
/// ("Version 1.1.0"). Null when the platform can't say (About then leaves the line out).
Future<String?> loadAppVersion() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  } on PlatformException catch (error) {
    debugPrint('Could not read the app version: $error');
    return null;
  } on MissingPluginException catch (error) {
    debugPrint('Could not read the app version: $error');
    return null;
  }
}
