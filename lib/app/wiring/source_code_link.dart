import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/settings/settings_ports.dart';
import 'app_navigation.dart';

/// Suzu's code, for everyone to read.
final Uri sourceCodePage = Uri.https('github.com', '/Alexc09/suzu');

/// What Suzu reads, keeps and sends. The App Store asks for a link to it inside the app.
final Uri privacyPolicyPage = Uri.https('www.usesuzu.com', '/privacy');

/// Opens a web page in the phone's browser; false when the phone has none. Tests replace it.
final webPageOpenerProvider = Provider<Future<bool> Function(Uri page)>(
  (ref) =>
      (page) => launchUrl(page, mode: LaunchMode.externalApplication),
);

/// "Open the code" in Settings › Open source.
final sourceCodeLinkOverride = openSourceCodeProvider.overrideWith(
  (ref) =>
      () => unawaited(_openPage(ref, sourceCodePage)),
);

/// The "Privacy policy" row of About.
final privacyPolicyLinkOverride = openPrivacyPolicyProvider.overrideWith(
  (ref) =>
      () => unawaited(_openPage(ref, privacyPolicyPage)),
);

Future<void> _openPage(Ref ref, Uri page) async {
  if (await _isOpened(ref.read(webPageOpenerProvider), page)) return;
  final key = ref.read(rootNavigatorKeyProvider);
  if (key.currentContext == null) return;
  // With the address, so that the user can open it elsewhere.
  final address = '${page.host}${page.path}';
  showRootSnackBar(key, message: appL10nOf(key).aboutSourceNotOpened(address));
}

Future<bool> _isOpened(Future<bool> Function(Uri page) open, Uri page) async {
  try {
    return await open(page);
  } on PlatformException {
    return false;
  }
}
