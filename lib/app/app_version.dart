import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The version line About shows, such as "1.0.0 (1)": pubspec's `version`, which the Android
/// build stamps into the app as its version name and code.
String appVersionLabel({
  required String version,
  required String buildNumber,
}) => buildNumber.isEmpty ? version : '$version ($buildNumber)';

/// Reads the installed app's version once at start. Null when the platform can't say (About
/// then leaves the line out).
Future<String?> loadAppVersion() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return appVersionLabel(
      version: info.version,
      buildNumber: info.buildNumber,
    );
  } on PlatformException catch (error) {
    debugPrint('Could not read the app version: $error');
    return null;
  } on MissingPluginException catch (error) {
    debugPrint('Could not read the app version: $error');
    return null;
  }
}
